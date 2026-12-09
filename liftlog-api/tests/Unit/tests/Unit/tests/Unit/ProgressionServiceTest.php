<?php

namespace Tests\Unit;

use App\Services\ProgressionService;
use PHPUnit\Framework\TestCase;

class ProgressionServiceTest extends TestCase
{
    private ProgressionService $service;

    protected function setUp(): void
    {
        parent::setUp();
        $this->service = new ProgressionService;
    }

    private function dumbbell(string $name = 'Zottman Curl', ?float $weight = 10.0, int $reps = 10, int $sets = 3): array
    {
        return [
            'plan_item_id' => 1, 'exercise_id' => 6, 'exercise_name' => $name,
            'type' => 'dumbbell', 'kind' => 'reps',
            'weight_kg' => $weight, 'target_reps' => $reps, 'target_sets' => $sets,
        ];
    }

    private function bodyweight(int $reps = 10, int $sets = 3): array
    {
        return [
            'plan_item_id' => 2, 'exercise_id' => 2, 'exercise_name' => 'Push-up',
            'type' => 'bodyweight', 'kind' => 'reps',
            'weight_kg' => null, 'target_reps' => $reps, 'target_sets' => $sets,
        ];
    }

    /** Satu sesi: $sets = jumlah set, tiap set $valid dari $total rep, pada $weight kg. */
    private function session(int $sets = 3, int $valid = 10, int $total = 10, ?float $weight = null): array
    {
        return ['sets' => array_fill(0, $sets, [
            'valid_reps' => $valid, 'total_reps' => $total, 'weight_kg' => $weight,
        ])];
    }

    public function test_less_than_two_sessions_is_insufficient_data(): void
    {
        $r = $this->service->decide($this->dumbbell(), [$this->session(3, 10, 10, 10.0)]);

        $this->assertSame('insufficient_data', $r['action']);
        $this->assertSame(1, $r['sessions_evaluated']);
        $this->assertNull($r['suggested']);

        $none = $this->service->decide($this->bodyweight(), []);
        $this->assertSame('insufficient_data', $none['action']);
        $this->assertSame(0, $none['sessions_evaluated']);
    }

    public function test_dumbbell_two_sessions_achieved_suggests_one_kg(): void
    {
        $s = $this->session(3, 10, 10, 10.0);
        $r = $this->service->decide($this->dumbbell('Zottman Curl', 10.0), [$s, $s]);

        $this->assertSame('increase_weight', $r['action']);
        $this->assertSame(11.0, $r['suggested']['weight_kg']);
        $this->assertSame(10, $r['suggested']['target_reps']);
        $this->assertSame(3, $r['suggested']['target_sets']);
        $this->assertSame(2, $r['sessions_evaluated']);
    }

    public function test_dumbbell_squat_suggests_two_kg(): void
    {
        $s = $this->session(3, 10, 10, 20.0);
        $r = $this->service->decide($this->dumbbell('Dumbbell Squat', 20.0), [$s, $s]);

        $this->assertSame('increase_weight', $r['action']);
        $this->assertSame(22.0, $r['suggested']['weight_kg']);
    }

    public function test_one_failed_session_keeps_weight(): void
    {
        $ok = $this->session(3, 10, 10, 10.0);
        $bad = $this->session(3, 8, 10, 10.0); // 8 < target 10
        $r = $this->service->decide($this->dumbbell(), [$ok, $bad]);

        $this->assertSame('maintain', $r['action']);
        $this->assertNull($r['suggested']);
    }

    public function test_two_failed_sessions_keep_weight(): void
    {
        $bad = $this->session(3, 8, 10, 10.0);
        $r = $this->service->decide($this->dumbbell(), [$bad, $bad]);

        $this->assertSame('maintain', $r['action']);
    }

    public function test_form_score_below_threshold_keeps_weight(): void
    {
        // rep valid memenuhi target (10), tetapi 10 dari 14 rep = 71% < 80%
        $s = $this->session(3, 10, 14, 10.0);
        $r = $this->service->decide($this->dumbbell(), [$s, $s]);

        $this->assertSame('maintain', $r['action']);
    }

    public function test_form_score_exactly_eighty_percent_passes(): void
    {
        // tepat 80%: 40 valid dari 50 rep (4 set x 10 valid)
        $eighty = ['sets' => [
            ['valid_reps' => 10, 'total_reps' => 13, 'weight_kg' => 10.0],
            ['valid_reps' => 10, 'total_reps' => 13, 'weight_kg' => 10.0],
            ['valid_reps' => 10, 'total_reps' => 12, 'weight_kg' => 10.0],
            ['valid_reps' => 10, 'total_reps' => 12, 'weight_kg' => 10.0],
        ]];
        $r = $this->service->decide($this->dumbbell('Zottman Curl', 10.0, 10, 4), [$eighty, $eighty]);
        $this->assertSame('increase_weight', $r['action']);

        // 40 dari 51 rep = 78,4% -> belum cukup
        $below = $eighty;
        $below['sets'][3]['total_reps'] = 13;
        $r = $this->service->decide($this->dumbbell('Zottman Curl', 10.0, 10, 4), [$below, $below]);
        $this->assertSame('maintain', $r['action']);
    }

    public function test_fewer_sets_than_target_is_not_achieved(): void
    {
        $s = $this->session(2, 10, 10, 10.0); // target 3 set, hanya 2
        $r = $this->service->decide($this->dumbbell(), [$s, $s]);

        $this->assertSame('maintain', $r['action']);
    }

    public function test_dumbbell_sessions_at_other_weight_are_insufficient(): void
    {
        // beban rencana sudah dinaikkan ke 12, dua sesi terakhir masih 10 kg
        $s = $this->session(3, 10, 10, 10.0);
        $r = $this->service->decide($this->dumbbell('Zottman Curl', 12.0), [$s, $s]);

        $this->assertSame('insufficient_data', $r['action']);
    }

    public function test_dumbbell_without_plan_weight_or_set_weight_is_insufficient(): void
    {
        $s = $this->session(3, 10, 10, 10.0);
        $this->assertSame('insufficient_data',
            $this->service->decide($this->dumbbell('Zottman Curl', null), [$s, $s])['action']);

        $noWeight = $this->session(3, 10, 10, null);
        $this->assertSame('insufficient_data',
            $this->service->decide($this->dumbbell(), [$noWeight, $noWeight])['action']);
    }

    public function test_bodyweight_below_cap_suggests_more_reps(): void
    {
        $s = $this->session(3, 10, 10);
        $r = $this->service->decide($this->bodyweight(10, 3), [$s, $s]);

        $this->assertSame('increase_reps', $r['action']);
        $this->assertSame(12, $r['suggested']['target_reps']);
        $this->assertSame(3, $r['suggested']['target_sets']);
    }

    public function test_bodyweight_rep_increase_is_clamped_to_cap(): void
    {
        $s = $this->session(3, 14, 14);
        $r = $this->service->decide($this->bodyweight(14, 3), [$s, $s]);

        $this->assertSame('increase_reps', $r['action']);
        $this->assertSame(ProgressionService::REP_CAP, $r['suggested']['target_reps']);
    }

    public function test_bodyweight_at_rep_cap_suggests_adding_a_set(): void
    {
        $s = $this->session(3, 15, 15);
        $r = $this->service->decide($this->bodyweight(15, 3), [$s, $s]);

        $this->assertSame('add_set', $r['action']);
        $this->assertSame(15, $r['suggested']['target_reps']);
        $this->assertSame(4, $r['suggested']['target_sets']);
    }

    public function test_bodyweight_at_rep_cap_and_max_sets_is_maintained(): void
    {
        $s = $this->session(ProgressionService::MAX_SETS, 15, 15);
        $r = $this->service->decide($this->bodyweight(15, ProgressionService::MAX_SETS), [$s, $s]);

        $this->assertSame('maintain', $r['action']);
        $this->assertNull($r['suggested']);
    }

    public function test_forearm_plank_is_ignored(): void
    {
        $plank = [
            'plan_item_id' => 3, 'exercise_id' => 4, 'exercise_name' => 'Forearm Plank',
            'type' => 'bodyweight', 'kind' => 'duration',
            'weight_kg' => null, 'target_reps' => null, 'target_sets' => 3,
        ];
        $s = $this->session(3, 0, 0);

        $this->assertNull($this->service->decide($plank, [$s, $s]));
    }

    public function test_only_two_latest_sessions_are_evaluated(): void
    {
        $ok = $this->session(3, 10, 10, 10.0);
        $bad = $this->session(3, 5, 10, 10.0);
        // dua terbaru tercapai, sesi lama gagal -> tetap naik
        $r = $this->service->decide($this->dumbbell(), [$ok, $ok, $bad, $bad]);

        $this->assertSame('increase_weight', $r['action']);
        $this->assertSame(2, $r['sessions_evaluated']);
    }
}