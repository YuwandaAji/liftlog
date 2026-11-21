<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\PersonalRecordService;
use Illuminate\Http\Request;

class PersonalRecordController extends Controller
{
    public function index(Request $request, PersonalRecordService $records)
    {
        return response()->json($records->latestForUser($request->user()->id));
    }
}