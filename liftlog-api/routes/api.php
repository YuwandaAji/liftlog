<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ExerciseController;
use App\Http\Controllers\Api\HistoryController;
use App\Http\Controllers\Api\PersonalRecordController;
use App\Http\Controllers\Api\PlanItemController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\ProfileOverviewController;
use App\Http\Controllers\Api\ProgramTemplateController;
use App\Http\Controllers\Api\RecommendationController;
use App\Http\Controllers\Api\StatsController;
use App\Http\Controllers\Api\WorkoutPlanController;
use App\Http\Controllers\Api\WorkoutSessionController;
use App\Http\Controllers\Api\WorkoutSetController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\ProgressionController;

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

Route::middleware('auth:sanctum')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/profile', [ProfileController::class, 'show']);
    Route::put('/profile', [ProfileController::class, 'update']);
    Route::get('/exercises', [ExerciseController::class, 'index']);
    Route::get('/exercises/{exercise}', [ExerciseController::class, 'show']);
    Route::get('/program-templates', [ProgramTemplateController::class, 'index']);
    Route::get('/program-templates/{programTemplate}', [ProgramTemplateController::class, 'show']);
    Route::get('/recommendation', RecommendationController::class);

    Route::post('/workout-plans/generate', [WorkoutPlanController::class, 'generate']);
    Route::get('/workout-plans/today', [WorkoutPlanController::class, 'today']);
    Route::get('/workout-plans', [WorkoutPlanController::class, 'index']);
    Route::get('/workout-plans/{workoutPlan}', [WorkoutPlanController::class, 'show']);
    Route::put('/workout-plans/{workoutPlan}/schedule', [WorkoutPlanController::class, 'schedule']);
    Route::post('/workout-plans/{workoutPlan}/items', [PlanItemController::class, 'store']);
    Route::put('/plan-items/{id}', [PlanItemController::class, 'update'])->whereNumber('id');
    Route::delete('/plan-items/{id}', [PlanItemController::class, 'destroy'])->whereNumber('id');
    Route::put('/workout-plans/{workoutPlan}/days/{day}/order', [PlanItemController::class, 'reorder'])->whereNumber('day');
    Route::get('/workout-plans/{workoutPlan}/progression', [ProgressionController::class, 'show']);

    Route::get('/workout-sessions/calendar', [WorkoutSessionController::class, 'calendar']);
    Route::get('/profile/overview', [ProfileOverviewController::class, 'show']);
    Route::get('/workout-sessions', [WorkoutSessionController::class, 'index']);
    Route::post('/workout-sessions', [WorkoutSessionController::class, 'store']);
    Route::get('/workout-sessions/{id}', [WorkoutSessionController::class, 'show'])->whereNumber('id');
    Route::put('/workout-sessions/{id}', [WorkoutSessionController::class, 'update'])->whereNumber('id');
    Route::put('/workout-sessions/{id}/finish', [WorkoutSessionController::class, 'finish'])->whereNumber('id');
    Route::delete('/workout-sessions/{id}', [WorkoutSessionController::class, 'destroy'])->whereNumber('id');
    Route::post('/workout-sessions/{id}/sets', [WorkoutSetController::class, 'store'])->whereNumber('id');
    Route::put('/workout-sets/{id}', [WorkoutSetController::class, 'update'])->whereNumber('id');

    Route::get('/personal-records', [PersonalRecordController::class, 'index']);
    Route::get('/stats/weekly', [StatsController::class, 'weekly']);
        Route::get('/history/charts', [HistoryController::class, 'charts']);
});