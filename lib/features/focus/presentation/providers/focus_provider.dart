import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/utils/app_logger.dart';

import '../../../../core/constants/app_constants.dart';
import '../../data/datasources/focus_local_datasource.dart';
import '../../data/models/focus_session_model.dart';
import '../../data/repositories/focus_repository_impl.dart';
import '../../domain/entities/focus_session_entity.dart';
import '../../domain/repositories/focus_repository.dart';

// ---------------------------------------------------------------------------
// Infrastructure providers
// ---------------------------------------------------------------------------

/// Hive box must be opened in main() and injected via overrideWithValue.
final focusSessionBoxProvider = Provider<Box<FocusSessionModel>>((ref) {
  throw UnimplementedError(
    'focusSessionBoxProvider must be overridden in main()',
  );
});

final focusLocalDataSourceProvider = Provider<FocusLocalDataSource>(
  (ref) => FocusLocalDataSourceImpl(ref.watch(focusSessionBoxProvider)),
);

final focusRepositoryProvider = Provider<FocusRepository>(
  (ref) => FocusRepositoryImpl(ref.watch(focusLocalDataSourceProvider)),
);

// ---------------------------------------------------------------------------
// Session stream / analytics providers
// ---------------------------------------------------------------------------

/// Live stream of all focus sessions sorted by startedAt descending.
final focusSessionsStreamProvider = StreamProvider<List<FocusSessionEntity>>(
  (ref) => ref.watch(focusRepositoryProvider).watchSessions(),
);

/// Total number of completed work sessions.
/// Overrides the stub declared in achievement_provider.dart.
final focusSessionsCountProvider = Provider<int>((ref) {
  final sessions =
      ref.watch(focusSessionsStreamProvider).valueOrNull ?? const [];
  return sessions.where((s) => s.isWorkSession && s.wasCompleted).length;
});

/// Total focus minutes accumulated today from completed work sessions.
final todayFocusMinutesProvider = Provider<int>((ref) {
  final sessions =
      ref.watch(focusSessionsStreamProvider).valueOrNull ?? const [];
  final today = _dayOf(DateTime.now());
  return sessions
      .where(
        (s) =>
            s.isWorkSession &&
            s.wasCompleted &&
            _dayOf(s.startedAt) == today,
      )
      .fold(0, (sum, s) => sum + s.durationMinutes);
});

/// Focus minutes per day for the last 7 days.
/// Index 0 = 6 days ago, index 6 = today.
final weeklyFocusMinutesProvider = Provider<List<int>>((ref) {
  final sessions =
      ref.watch(focusSessionsStreamProvider).valueOrNull ?? const [];
  final counts = List.filled(7, 0);
  final today = _dayOf(DateTime.now());
  for (final s in sessions) {
    if (!s.isWorkSession || !s.wasCompleted) continue;
    final diff = today.difference(_dayOf(s.startedAt)).inDays;
    if (diff >= 0 && diff < 7) {
      counts[6 - diff] += s.durationMinutes;
    }
  }
  return counts;
});

DateTime _dayOf(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

// ---------------------------------------------------------------------------
// Focus phase enum
// ---------------------------------------------------------------------------

enum FocusPhase { idle, work, shortBreak, longBreak }

extension FocusPhaseX on FocusPhase {
  String get label {
    switch (this) {
      case FocusPhase.idle:
      case FocusPhase.work:
        return 'Focus';
      case FocusPhase.shortBreak:
        return 'Short Break';
      case FocusPhase.longBreak:
        return 'Long Break';
    }
  }

  String get motivationalLabel {
    switch (this) {
      case FocusPhase.idle:
      case FocusPhase.work:
        return 'Stay focused';
      case FocusPhase.shortBreak:
        return 'Take a breath';
      case FocusPhase.longBreak:
        return 'Great work! Rest well';
    }
  }

  int get defaultSeconds {
    switch (this) {
      case FocusPhase.idle:
      case FocusPhase.work:
        return AppConstants.pomodoroWorkMinutes * 60;
      case FocusPhase.shortBreak:
        return AppConstants.pomodoroShortBreakMinutes * 60;
      case FocusPhase.longBreak:
        return AppConstants.pomodoroLongBreakMinutes * 60;
    }
  }
}

// ---------------------------------------------------------------------------
// Timer run state
// ---------------------------------------------------------------------------

enum TimerRunState { idle, running, paused }

// ---------------------------------------------------------------------------
// FocusState
// ---------------------------------------------------------------------------

class FocusState {
  final FocusPhase phase;
  final TimerRunState runState;
  final int remainingSeconds;
  final int sessionsCompleted;
  final String? linkedTodoId;
  final DateTime? sessionStartedAt;

  // Legacy fields kept for UI compatibility.
  final int todaySessionCount;
  final int todayFocusMinutes;

  FocusState({
    this.phase = FocusPhase.idle,
    this.runState = TimerRunState.idle,
    int? remainingSeconds,
    this.sessionsCompleted = 0,
    this.linkedTodoId,
    this.sessionStartedAt,
    this.todaySessionCount = 0,
    this.todayFocusMinutes = 0,
  }) : remainingSeconds =
            remainingSeconds ?? AppConstants.pomodoroWorkMinutes * 60;

  // Aliases kept for backward compatibility with any UI already referencing
  // the original field name.
  int get sessionsCompletedInSet => sessionsCompleted % 4;

  int get totalSeconds => phase.defaultSeconds;

  double get progressFraction {
    if (totalSeconds == 0) return 0.0;
    return ((totalSeconds - remainingSeconds) / totalSeconds).clamp(0.0, 1.0);
  }

  String get formattedTime {
    final m = remainingSeconds ~/ 60;
    final s = remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get phaseLabel => phase.label;

  bool get isRunning => runState == TimerRunState.running;
  bool get isPaused => runState == TimerRunState.paused;
  bool get isIdle => runState == TimerRunState.idle;

  FocusState copyWith({
    FocusPhase? phase,
    TimerRunState? runState,
    int? remainingSeconds,
    int? sessionsCompleted,
    String? linkedTodoId,
    bool clearLinkedTodoId = false,
    DateTime? sessionStartedAt,
    bool clearSessionStartedAt = false,
    int? todaySessionCount,
    int? todayFocusMinutes,
  }) {
    return FocusState(
      phase: phase ?? this.phase,
      runState: runState ?? this.runState,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      sessionsCompleted: sessionsCompleted ?? this.sessionsCompleted,
      linkedTodoId:
          clearLinkedTodoId ? null : (linkedTodoId ?? this.linkedTodoId),
      sessionStartedAt: clearSessionStartedAt
          ? null
          : (sessionStartedAt ?? this.sessionStartedAt),
      todaySessionCount: todaySessionCount ?? this.todaySessionCount,
      todayFocusMinutes: todayFocusMinutes ?? this.todayFocusMinutes,
    );
  }
}

// ---------------------------------------------------------------------------
// FocusNotifier
// ---------------------------------------------------------------------------

final focusStateProvider =
    StateNotifierProvider<FocusNotifier, FocusState>((ref) {
  return FocusNotifier(ref);
});

class FocusNotifier extends StateNotifier<FocusState> {
  static const _uuid = Uuid();

  final Ref _ref;
  Timer? _timer;

  FocusNotifier(this._ref) : super(FocusState());

  FocusRepository get _repo => _ref.read(focusRepositoryProvider);

  // ── Public API ────────────────────────────────────────────────────────────

  /// Starts a new timer. If called while paused, resumes. If already running,
  /// this is a no-op.
  void start({String? todoId}) {
    if (state.isRunning) return;

    final now = DateTime.now();
    if (state.phase == FocusPhase.idle) {
      // Fresh start — enter work phase.
      state = state.copyWith(
        phase: FocusPhase.work,
        runState: TimerRunState.running,
        remainingSeconds: FocusPhase.work.defaultSeconds,
        linkedTodoId: todoId,
        sessionStartedAt: now,
      );
    } else {
      // Resume from paused state.
      state = state.copyWith(
        runState: TimerRunState.running,
        linkedTodoId: todoId ?? state.linkedTodoId,
        sessionStartedAt: state.sessionStartedAt ?? now,
      );
    }

    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _tick().ignore(),
    );
  }

  void pause() {
    if (!state.isRunning) return;
    _timer?.cancel();
    _timer = null;
    state = state.copyWith(runState: TimerRunState.paused);
  }

  void resume() => start();

  /// Skips the current phase without saving a completed session.
  void skip() {
    _timer?.cancel();
    _timer = null;
    _advancePhase(completed: false);
  }

  /// Resets the timer back to the initial idle state.
  void reset() {
    _timer?.cancel();
    _timer = null;
    state = FocusState();
  }

  /// Links (or unlinks) a todo to the current session.
  void linkTodo(String? todoId) {
    if (todoId == null) {
      state = state.copyWith(clearLinkedTodoId: true);
    } else {
      state = state.copyWith(linkedTodoId: todoId);
    }
  }

  // ── Legacy UI-driven tick (kept for backward compat) ──────────────────────

  /// Called each second by a UI-level ticker if preferred over the internal
  /// Timer. The internal Timer and this method are mutually exclusive — using
  /// [start] activates the internal Timer; call [tick] only when managing the
  /// ticker externally.
  void tick() {
    _tick().ignore();
  }

  // ── Internal ──────────────────────────────────────────────────────────────

  Future<void> _tick() async {
    if (!state.isRunning) return;

    final newRemaining = state.remainingSeconds - 1;
    if (newRemaining <= 0) {
      _timer?.cancel();
      _timer = null;
      if (state.phase == FocusPhase.work) {
        // Await the Hive write before advancing the phase so the session is
        // persisted even if the app is backgrounded immediately after.
        await _saveCompletedSession();
      }
      _advancePhase(completed: true);
    } else {
      state = state.copyWith(remainingSeconds: newRemaining);
    }
  }

  void _advancePhase({required bool completed}) {
    final now = DateTime.now();
    var newSessions = state.sessionsCompleted;
    var todaySessions = state.todaySessionCount;
    var todayMinutes = state.todayFocusMinutes;

    if (completed && state.phase == FocusPhase.work) {
      newSessions++;
      todaySessions++;
      todayMinutes += AppConstants.pomodoroWorkMinutes;
    }

    final FocusPhase nextPhase;
    switch (state.phase) {
      case FocusPhase.idle:
        nextPhase = FocusPhase.work;
      case FocusPhase.work:
        final isLongBreak =
            newSessions % AppConstants.pomodoroSessionsBeforeLongBreak == 0 &&
                newSessions > 0;
        nextPhase =
            isLongBreak ? FocusPhase.longBreak : FocusPhase.shortBreak;
      case FocusPhase.shortBreak:
      case FocusPhase.longBreak:
        nextPhase = FocusPhase.work;
    }

    state = state.copyWith(
      phase: nextPhase,
      runState: TimerRunState.running,
      remainingSeconds: nextPhase.defaultSeconds,
      sessionsCompleted: newSessions,
      sessionStartedAt: now,
      todaySessionCount: todaySessions,
      todayFocusMinutes: todayMinutes,
    );

    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _tick().ignore(),
    );
  }

  Future<void> _saveCompletedSession() async {
    final startedAt = state.sessionStartedAt ?? DateTime.now();
    final endedAt = DateTime.now();
    final durationMinutes =
        endedAt.difference(startedAt).inMinutes.clamp(1, 999);

    final entity = FocusSessionEntity(
      id: _uuid.v4(),
      todoId: state.linkedTodoId,
      startedAt: startedAt,
      endedAt: endedAt,
      durationMinutes: durationMinutes,
      type: FocusSessionType.work,
      wasCompleted: true,
    );

    try {
      await _repo.saveSession(entity);
    } catch (e, st) {
      AppLogger.e('FocusNotifier: failed to save completed session', e, st);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}

// ---------------------------------------------------------------------------
// Convenience re-export providers (backward-compatible aliases)
// ---------------------------------------------------------------------------

/// The main focus provider — alias of [focusStateProvider].
/// Kept for any UI files that reference [focusProvider] directly.
final focusProvider = focusStateProvider;

/// Convenience: today's focus minutes derived from the timer state
/// (in-memory counter, before the next app restart).
final focusMinutesTodayProvider = Provider<int>((ref) {
  return ref.watch(focusStateProvider).todayFocusMinutes;
});

/// Convenience: today's completed work session count from the timer state.
final focusSessionsTodayProvider = Provider<int>((ref) {
  return ref.watch(focusStateProvider).todaySessionCount;
});
