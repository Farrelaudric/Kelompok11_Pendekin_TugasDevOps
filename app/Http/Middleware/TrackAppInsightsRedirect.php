<?php

namespace App\Http\Middleware;

use Closure;
use DateTimeImmutable;
use DateTimeZone;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class TrackAppInsightsRedirect
{
    public function handle(Request $request, Closure $next): Response
    {
        $request->attributes->set('_ai_start', microtime(true));

        $response = $next($request);

        $start = (float) $request->attributes->get('_ai_start', microtime(true));
        $durationMs = max(0.0, (microtime(true) - $start) * 1000.0);
        $request->attributes->set('_ai_duration_ms', $durationMs);

        return $response;
    }

    public function terminate(Request $request, Response $response): void
    {
        $connStr = (string) config('appinsights.connection_string', '');
        if ($connStr === '') {
            return;
        }

        $parts = [];
        foreach (explode(';', $connStr) as $segment) {
            $kv = explode('=', trim($segment), 2);
            if (count($kv) === 2 && $kv[0] !== '') {
                $parts[strtolower(trim($kv[0]))] = trim($kv[1]);
            }
        }

        $iKey = $parts['instrumentationkey'] ?? '';
        $ingestion = rtrim($parts['ingestionendpoint'] ?? '', '/');
        if ($iKey === '' || $ingestion === '' || !function_exists('curl_init')) {
            return;
        }

        $durationMs = (float) $request->attributes->get('_ai_duration_ms', 0.0);
        $totalSeconds = $durationMs / 1000.0;
        $whole = (int) floor($totalSeconds);
        $hours = intdiv($whole, 3600);
        $minutes = intdiv($whole % 3600, 60);
        $seconds = $whole % 60;
        $micros = (int) round(($totalSeconds - $whole) * 1000000);
        if ($micros >= 1000000) {
            $micros -= 1000000;
            $seconds++;
            if ($seconds >= 60) {
                $seconds -= 60;
                $minutes++;
            }
            if ($minutes >= 60) {
                $minutes -= 60;
                $hours++;
            }
        }
        $durationFormatted = sprintf('%02d:%02d:%02d.%06d0', $hours, $minutes, $seconds, $micros);

        $statusCode = $response->getStatusCode();
        $timestamp = (new DateTimeImmutable('now', new DateTimeZone('UTC')))->format('Y-m-d\TH:i:s.v\Z');
        $code = (string) $request->route('code', '');

        $payload = json_encode([[
            'name' => 'Microsoft.ApplicationInsights.Request',
            'time' => $timestamp,
            'iKey' => $iKey,
            'tags' => [
                'ai.cloud.role' => 'web-k11-pendekin',
                'ai.cloud.roleInstance' => (string) gethostname(),
                'ai.operation.id' => bin2hex(random_bytes(16)),
                'ai.operation.name' => 'GET /{code}',
            ],
            'data' => [
                'baseType' => 'RequestData',
                'baseData' => [
                    'ver' => 2,
                    'id' => bin2hex(random_bytes(8)),
                    'name' => 'GET /{code}',
                    'duration' => $durationFormatted,
                    'responseCode' => (string) $statusCode,
                    'success' => $statusCode < 400,
                    'url' => $request->fullUrl(),
                    'properties' => [
                        'short_code' => $code,
                        'route' => 'short-links.redirect',
                        'app' => 'pendekin',
                    ],
                ],
            ],
        ]]);

        if ($payload === false) {
            return;
        }

        try {
            $ch = curl_init($ingestion . '/v2/track');
            curl_setopt_array($ch, [
                CURLOPT_POST => true,
                CURLOPT_POSTFIELDS => $payload,
                CURLOPT_HTTPHEADER => ['Content-Type: application/json'],
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_CONNECTTIMEOUT_MS => 1000,
                CURLOPT_TIMEOUT_MS => 2000,
            ]);
            $result = curl_exec($ch);
            $httpCode = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
            curl_close($ch);

            if ($result === false || $httpCode >= 400) {
                error_log('[AppInsights] Failed HTTP ' . $httpCode);
            }
        } catch (\Throwable $e) {
            error_log('[AppInsights] Exception: ' . $e->getMessage());
        }
    }
}
