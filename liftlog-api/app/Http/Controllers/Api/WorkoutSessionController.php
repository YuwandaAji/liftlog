<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\WorkoutSession;
use App\Services\SessionSummaryService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use App\Models\WorkoutPlan;
use Carbon\Carbon;

class WorkoutSessionController extends Controller
{
    private const SETS = 'sets.exercise:id,name,type,kind,camera_position';

    public function __construct(private SessionSummaryService $summary) {}

        public function index(Request $request)
    {
        $userId = $request->user()->id;

        $sessions = WorkoutSession::where('user_id', $userId)
            ->whereNotNull('ended_at')
            ->with(['plan:id,name', 'plan.schedules', 'sets.exercise:id,name'])
            ->orderByDesc('started_at')
            ->limit(100)
            ->get()
            ->map(function ($s) {
                $valid = (int) $s->sets->sum('valid_reps');
                $total = (int) $s->sets->sum('total_reps');

                return [
                    'id' => $s->id,
                    'started_at' => $s->started_at,
                    'ended_at' => $s->ended_at,
                    'plan_name' => $s->plan?->name,
                    'day_number' => $s->plan?->schedules
                        ->firstWhere('weekday', $s->started_at->dayOfWeekIso)?->day_number,
                    'sets_count' => $s->sets->count(),
                    'valid_reps' => $valid,
                    'total_reps' => $total,
                    'form_score' => $total > 0 ? round($valid / $total, 3) : null,
                    'duration_seconds' => (int) $s->started_at->diffInSeconds($s->ended_at),
                    'exercise_names' => $s->sets->sortBy('id')->pluck('exercise.name')
                        ->unique()->values()->all(),
                ];
            });

        $month = WorkoutSession::where('user_id', $userId)
            ->whereNotNull('ended_at')
            ->whereBetween('started_at', [now()->startOfMonth(), now()->endOfMonth()])
            ->with('sets:id,workout_session_id,valid_reps,total_reps')
            ->get();
        $monthValid = (int) $month->sum(fn ($s) => $s->sets->sum('valid_reps'));
        $monthTotal = (int) $month->sum(fn ($s) => $s->sets->sum('total_reps'));

        return response()->json([
            'month' => [
                'year' => now()->year,
                'month' => now()->month,
                'sessions' => $month->count(),
                'valid_reps' => $monthValid,
                'form_score' => $monthTotal > 0 ? round($monthValid / $monthTotal, 3) : null,
            ],
            'sessions' => $sessions,
        ]);
    }

    public function store(Request $request)
    {
        $userId = $request->user()->id;

        $data = $request->validate([
            'workout_plan_id' => [
                'nullable',
                'integer',
                Rule::exists('workout_plans', 'id')->where('user_id', $userId),
            ],
        ]);
        $planId = $data['workout_plan_id'] ?? null;

        // Lanjutkan sesi yang belum selesai hari ini (mis. aplikasi ditutup di tengah latihan)
        $open = WorkoutSession::where('user_id', $userId)
            ->where('workout_plan_id', $planId)
            ->whereNull('ended_at')
            ->whereDate('started_at', today())
            ->latest('started_at')
            ->first();

        if ($open) {
            return response()->json($open->load(self::SETS), 200);
        }

        $session = WorkoutSession::create([
            'user_id' => $userId,
            'workout_plan_id' => $planId,
            'started_at' => now(),
        ]);

        return response()->json($session->load(self::SETS), 201);
    }

    public function show(Request $request, int $id)
    {
        $session = $this->findOwned($request, $id)->load(['plan:id,name', self::SETS]);

        return response()->json($this->payload($session));
    }

    public function update(Request $request, int $id)
    {
        $session = $this->findOwned($request, $id);

        $data = $request->validate([
            'notes' => ['nullable', 'string', 'max:1000'],
        ]);

        $session->update(['notes' => $data['notes'] ?? null]);

        return response()->json($session);
    }

    public function finish(Request $request, int $id)
    {
        $session = $this->findOwned($request, $id);

        if (! $session->sets()->exists()) {
            return response()->json(['message' => 'Belum ada set yang disimpan.'], 422);
        }

        if (! $session->ended_at) {
            $session->update(['ended_at' => now()]);
        }

        $session->load(['plan:id,name', self::SETS]);

        return response()->json($this->payload($session));
    }

    public function destroy(Request $request, int $id)
    {
        $this->findOwned($request, $id)->delete();

        return response()->noContent();
    }

    private function findOwned(Request $request, int $id): WorkoutSession
    {
        return WorkoutSession::where('user_id', $request->user()->id)->findOrFail($id);
    }

    private function payload(WorkoutSession $session): array
    {
        return array_merge($session->toArray(), ['summary' => $this->summary->build($session)]);
    }

        /** Kalender satu bulan: tanda terjadwal, jumlah sesi, skor form, dan daftar sesi per tanggal. */
    public function calendar(Request $request)
    {
        $userId = $request->user()->id;
        $data = $request->validate(['month' => 'nullable|date_format:Y-m']);

        $first = isset($data['month'])
            ? Carbon::parse($data['month'].'-01')->startOfMonth()
            : now()->startOfMonth();
        $last = $first->copy()->endOfMonth();

        $plan = WorkoutPlan::where('user_id', $userId)->where('is_active', true)->latest('id')->first();
        $weekdays = $plan ? $plan->schedules()->pluck('weekday')->map(fn ($d) => (int) $d)->all() : [];
        $planStart = $plan?->created_at?->copy()->startOfDay();

        $byDate = WorkoutSession::where('user_id', $userId)
            ->whereNotNull('ended_at')
            ->whereBetween('started_at', [$first, $last])
            ->with(['plan:id,name', 'sets.exercise:id,name'])
            ->orderBy('started_at')
            ->get()
            ->groupBy(fn ($s) => $s->started_at->toDateString());

        $days = [];
        $monthSessions = 0;
        $monthValid = 0;
        $monthTotal = 0;
        $target = 0;

        for ($d = $first->copy(); $d->lte($last); $d->addDay()) {
            $date = $d->toDateString();
            $scheduled = $plan !== null
                && in_array($d->dayOfWeekIso, $weekdays, true)
                && ($planStart === null || $d->gte($planStart));
            $sessions = $byDate->get($date, collect());

            $valid = (int) $sessions->sum(fn ($s) => $s->sets->sum('valid_reps'));
            $total = (int) $sessions->sum(fn ($s) => $s->sets->sum('total_reps'));

            $monthSessions += $sessions->count();
            $monthValid += $valid;
            $monthTotal += $total;
            if ($scheduled) {
                $target++;
            }

            $days[] = [
                'date' => $date,
                'terjadwal' => $scheduled,
                'jumlah_sesi' => $sessions->count(),
                'skor_form' => $total > 0 ? round($valid / $total, 3) : null,
                'sessions' => $sessions->map(function ($s) {
                    $v = (int) $s->sets->sum('valid_reps');
                    $t = (int) $s->sets->sum('total_reps');

                    return [
                        'id' => $s->id,
                        'title' => $this->sessionTitle($s),
                        'valid_reps' => $v,
                        'form_score' => $t > 0 ? round($v / $t, 3) : null,
                        'minutes' => (int) round($s->started_at->diffInSeconds($s->ended_at) / 60),
                    ];
                })->values()->all(),
            ];
        }

        return response()->json([
            'month' => $first->format('Y-m'),
            'days' => $days,
            'summary' => [
                'sessions' => $monthSessions,
                'target' => $target,
                'form_score' => $monthTotal > 0 ? round($monthValid / $monthTotal, 3) : null,
            ],
        ]);
    }

    private function sessionTitle(WorkoutSession $session): string
    {
        if ($session->plan) {
            return $session->plan->name;
        }

        $names = $session->sets->pluck('exercise.name')->filter()->unique()->values();

        return $names->count() === 1 ? $names->first() : 'Latihan bebas';
    }
}