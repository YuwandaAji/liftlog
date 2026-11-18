<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\WorkoutSession;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class WorkoutSessionController extends Controller
{
    public function index(Request $request)
    {
        $sessions = WorkoutSession::where('user_id', $request->user()->id)
            ->with('plan:id,name')
            ->withCount('sets')
            ->withSum('sets as valid_reps_total', 'valid_reps')
            ->withSum('sets as total_reps_total', 'total_reps')
            ->orderByDesc('started_at')
            ->limit(100)
            ->get();

        return response()->json($sessions);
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
            return response()->json($open->load('sets.exercise:id,name,type,kind'), 200);
        }

        $session = WorkoutSession::create([
            'user_id' => $userId,
            'workout_plan_id' => $planId,
            'started_at' => now(),
        ]);

        return response()->json($session->load('sets.exercise:id,name,type,kind'), 201);
    }

    public function show(Request $request, int $id)
    {
        $session = $this->findOwned($request, $id)
            ->load(['plan:id,name', 'sets.exercise:id,name,type,kind']);

        return response()->json($this->withSummary($session));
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

        $session->load(['plan:id,name', 'sets.exercise:id,name,type,kind']);

        return response()->json($this->withSummary($session));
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

    private function withSummary(WorkoutSession $session): array
    {
        $sets = $session->sets;
        $valid = (int) $sets->sum('valid_reps');
        $total = (int) $sets->sum('total_reps');

        return array_merge($session->toArray(), [
            'summary' => [
                'sets_count' => $sets->count(),
                'valid_reps' => $valid,
                'total_reps' => $total,
                'form_score' => $total > 0 ? round($valid / $total, 3) : null,
                'duration_seconds' => $session->ended_at
                    ? (int) $session->started_at->diffInSeconds($session->ended_at)
                    : null,
            ],
        ]);
    }
}