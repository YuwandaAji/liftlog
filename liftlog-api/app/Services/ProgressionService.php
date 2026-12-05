<?php

namespace App\Services;

/**
 * Logika keputusan saran progresi (murni: tanpa query, tanpa database).
 * Data sesi disiapkan oleh ProgressionController.
 */
class ProgressionService
{
    // Semua angka aturan ada di sini.
    public const SESSIONS_REQUIRED = 2;      // jumlah sesi berturut-turut yang dievaluasi
    public const SESSION_LOOKBACK = 40;      // batas sesi rencana yang dibaca controller
    public const MIN_FORM_PERCENT = 80;      // skor form minimal (0,8) dalam persen bulat
    public const REP_STEP = 2;               // kenaikan target rep bodyweight
    public const REP_CAP = 15;               // batas atas target rep bodyweight
    public const MAX_SETS = 5;               // batas jumlah set untuk saran tambah set
    public const WEIGHT_STEP_KG = 1.0;       // kenaikan beban dumbbell bawaan
    public const WEIGHT_STEP_BY_EXERCISE = ['Dumbbell Squat' => 2.0];

    private const WEIGHT_EPSILON = 0.05;

    /**
     * @param array $item     plan_item_id, exercise_id, exercise_name, type, kind,
     *                        weight_kg, target_reps, target_sets
     * @param array $sessions sesi terbaru lebih dulu; tiap sesi ['sets' => [['valid_reps','total_reps','weight_kg'], ...]]
     *                        (hanya set gerakan ini, sesi rencana yang sama dan hari rencana yang sama)
     * @return array|null null untuk gerakan durasi (Forearm Plank diabaikan)
     */
    public function decide(array $item, array $sessions): ?array
    {
        if (($item['kind'] ?? 'reps') === 'duration') {
            return null;
        }

        $window = array_slice(array_values($sessions), 0, self::SESSIONS_REQUIRED);
        $weight = $item['weight_kg'] ?? null;
        $reps = $item['target_reps'] ?? null;
        $sets = (int) $item['target_sets'];
        $dumbbell = ($item['type'] ?? '') === 'dumbbell';

        $base = [
            'plan_item_id' => $item['plan_item_id'],
            'exercise_id' => $item['exercise_id'],
            'exercise_name' => $item['exercise_name'],
            'day_number' => $item['day_number'] ?? null,
            'current' => ['weight_kg' => $weight, 'target_reps' => $reps, 'target_sets' => $sets],
            'sessions_evaluated' => count($window),
        ];

        if (count($window) < self::SESSIONS_REQUIRED) {
            return $this->done($base, 'insufficient_data',
                'Data belum cukup. Saran muncul setelah '.self::SESSIONS_REQUIRED.' sesi rencana yang memuat gerakan ini.');
        }
        if ($reps === null) {
            return $this->done($base, 'insufficient_data', 'Target rep pada rencana belum diatur.');
        }
        if ($dumbbell) {
            if ($weight === null) {
                return $this->done($base, 'insufficient_data', 'Beban pada rencana belum diatur, saran beban belum bisa dihitung.');
            }
            foreach ($window as $session) {
                if (! $this->weightMatches($session, (float) $weight)) {
                    return $this->done($base, 'insufficient_data',
                        'Beban pada sesi terakhir berbeda dari beban rencana, data belum cukup.');
                }
            }
        }

        $hits = 0;
        foreach ($window as $session) {
            if ($this->achieved($session, (int) $reps, $sets)) {
                $hits++;
            }
        }

        if ($hits < self::SESSIONS_REQUIRED) {
            $what = $dumbbell ? 'Beban' : 'Target';

            return $this->done($base, 'maintain',
                "Target dan skor form baru terpenuhi di {$hits} dari ".self::SESSIONS_REQUIRED." sesi terakhir. {$what} dipertahankan dulu.");
        }

        $ok = 'Target tercapai dengan skor form minimal '.self::MIN_FORM_PERCENT.'% di '.self::SESSIONS_REQUIRED.' sesi berturut-turut.';

        if ($dumbbell) {
            $step = self::WEIGHT_STEP_BY_EXERCISE[$item['exercise_name']] ?? self::WEIGHT_STEP_KG;
            $new = round((float) $weight + $step, 1);

            return $this->done($base, 'increase_weight',
                "{$ok} Beban dapat dinaikkan dari {$this->n($weight)} kg menjadi {$this->n($new)} kg.",
                ['weight_kg' => $new, 'target_reps' => $reps, 'target_sets' => $sets]);
        }

        if ($reps < self::REP_CAP) {
            $new = min(self::REP_CAP, $reps + self::REP_STEP);

            return $this->done($base, 'increase_reps',
                "{$ok} Target rep dapat dinaikkan dari {$reps} menjadi {$new}.",
                ['weight_kg' => null, 'target_reps' => $new, 'target_sets' => $sets]);
        }

        if ($sets < self::MAX_SETS) {
            $new = $sets + 1;

            return $this->done($base, 'add_set',
                "{$ok} Target rep sudah di batas atas (".self::REP_CAP."), jumlah set dapat ditambah dari {$sets} menjadi {$new}.",
                ['weight_kg' => null, 'target_reps' => $reps, 'target_sets' => $new]);
        }

        return $this->done($base, 'maintain',
            'Target rep dan jumlah set sudah di batas atas, rencana dipertahankan.');
    }

    private function achieved(array $session, int $targetReps, int $targetSets): bool
    {
        $sets = $session['sets'] ?? [];
        if (count($sets) < $targetSets) {
            return false;
        }

        $valid = 0;
        $total = 0;
        foreach ($sets as $set) {
            if ((int) $set['valid_reps'] < $targetReps) {
                return false;
            }
            $valid += (int) $set['valid_reps'];
            $total += (int) $set['total_reps'];
        }

        // valid/total >= MIN_FORM_PERCENT/100, dihitung dengan bilangan bulat (tanpa galat float)
        return $total > 0 && $valid * 100 >= $total * self::MIN_FORM_PERCENT;
    }

    private function weightMatches(array $session, float $planWeight): bool
    {
        foreach ($session['sets'] ?? [] as $set) {
            $w = $set['weight_kg'] ?? null;
            if ($w === null || abs((float) $w - $planWeight) >= self::WEIGHT_EPSILON) {
                return false;
            }
        }

        return true;
    }

    private function done(array $base, string $action, string $reason, ?array $suggested = null): array
    {
        return [
            'plan_item_id' => $base['plan_item_id'],
            'exercise_id' => $base['exercise_id'],
            'exercise_name' => $base['exercise_name'],
            'day_number' => $base['day_number'],
            'action' => $action,
            'current' => $base['current'],
            'suggested' => $suggested,
            'reason' => $reason,
            'sessions_evaluated' => $base['sessions_evaluated'],
        ];
    }

    /** 12.0 -> "12", 12.5 -> "12,5" */
    private function n(float|int $v): string
    {
        return rtrim(rtrim(number_format((float) $v, 1, ',', ''), '0'), ',');
    }
}