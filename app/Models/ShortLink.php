<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class ShortLink extends Model
{
    use HasFactory;

    protected $table = 'short_links';

    protected $fillable = [
        'code',
        'original_url',
        'expires_at',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'expires_at' => 'datetime',
            'is_active' => 'boolean',
        ];
    }

    public function clicks(): HasMany
    {
        return $this->hasMany(LinkClick::class, 'short_link_id');
    }

    public function getDailyStats(): Collection
    {
        return $this->clicks()
            ->selectRaw('DATE(clicked_at) as click_date, COUNT(*) as total_clicks')
            ->groupBy('click_date')
            ->orderByDesc('click_date')
            ->get();
    }

    public function isExpired(): bool
    {
        return $this->expires_at !== null && $this->expires_at->isPast();
    }

    public function getStatusLabelAttribute(): string
    {
        if (! $this->is_active) {
            return 'Nonaktif';
        }

        if ($this->isExpired()) {
            return 'Expired';
        }

        return 'Aktif';
    }

    public function getFormattedExpiresAtAttribute(): string
    {
        if (! $this->expires_at) {
            return 'Tidak ada';
        }

        return $this->expires_at->locale('id')->translatedFormat('d F Y, H:i');
    }

    public function canBeDeactivated(): bool
    {
        return $this->is_active && ! $this->isExpired();
    }

    public static function generateUniqueCode(int $length = 6): string
    {
        $characters = '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';
        $charLength = strlen($characters);
        $maxAttempts = 10;
        $attempt = 0;

        do {
            $code = '';
            for ($i = 0; $i < $length; $i++) {
                $code .= $characters[random_int(0, $charLength - 1)];
            }
            $attempt++;

            if ($attempt > $maxAttempts) {
                throw new \RuntimeException('Gagal menghasilkan kode unik. Silakan coba lagi.');
            }
        } while (static::where('code', $code)->exists());

        return $code;
    }
}
