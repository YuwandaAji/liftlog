<?php

namespace App\Services;

use App\Models\WorkoutSession;
use Carbon\Carbon;
use Illuminate\Support\Collection;

class StreakService
{
    /** Rantai hari berjalan, dihitung mundur dari hari ini (aturan: lihat CONTEXT.md). */
    public function current(int $userId, array $scheduled): int
    {
        $done = $this->doneDates($userId, now()->subDays(120)->startOfDay());

        $streak = 0;
        for ($i = 0; $i < 120; $i++) {
            $day = now()->subDays($i);

            if ($done->has($day->toDateString())) {
                $streak++;
                continue;
            }

            $isScheduled = $scheduled === [] || in_array($day->dayOfWeekIso, $scheduled, true);
            if (! $isScheduled || $i === 0) {
                continue;
            }
            break;
        }

        return $streak;
    }

    /** Rantai terpanjang sepanjang riwayat dengan aturan yang sama. */
    public function best(int $userId, array $scheduled): int
    {
        $done = $this->doneDates($userId, null);
        if ($done->isEmpty()) {
            return 0;
        }

        $best = 0;
        $run = 0;
        for ($d = Carbon::parse($done->keys()->min())->startOfDay(); $d->lte(now()); $d->addDay()) {
            if ($done->has($d->toDateString())) {
                $run++;
                $best = max($best, $run);
                continue;
            }

            $isScheduled = $scheduled === [] || in_array($d->dayOfWeekIso, $scheduled, true);
            if ($isScheduled && ! $d->isToday()) {
                $run = 0;
            }
        }

        return $best;
    }

    /** Kumpulan tanggal (Y-m-d) yang punya sesi selesai, berkunci tanggal. */
    private function doneDates(int $userId, ?Carbon $since): Collection
    {
        $query = WorkoutSession::where('user_id', $userId)->whereNotNull('ended_at');
        if ($since) {
            $query->where('started_at', '>=', $since);
        }

        return $query->pluck('started_at')
            ->map(fn ($d) => $d->toDateString())
            ->unique()
            ->flip();
    }
}