import 'package:flutter/material.dart';
import 'package:horopic/pages/upload_helper/upload_status.dart';
import 'package:horopic/pages/upload_helper/upload_task.dart';

/// 上传队列管理工具栏
///
/// 提供 开始/暂停/继续/取消 以及 重试失败/清除已完成/清除失败/清空 等批量操作，
/// 并实时显示各类状态的任务数量。
class UploadQueueToolbar extends StatefulWidget {
  final List<UploadTask?> tasks;
  final VoidCallback onStartAll;
  final VoidCallback onPauseAll;
  final VoidCallback onResumeAll;
  final VoidCallback onCancelAll;
  final VoidCallback onRetryFailed;
  final VoidCallback onClearCompleted;
  final VoidCallback onClearFailed;
  final VoidCallback onClearAll;

  const UploadQueueToolbar({
    super.key,
    required this.tasks,
    required this.onStartAll,
    required this.onPauseAll,
    required this.onResumeAll,
    required this.onCancelAll,
    required this.onRetryFailed,
    required this.onClearCompleted,
    required this.onClearFailed,
    required this.onClearAll,
  });

  @override
  State<UploadQueueToolbar> createState() => UploadQueueToolbarState();
}

class UploadQueueToolbarState extends State<UploadQueueToolbar> {
  final Set<ValueNotifier<UploadStatus>> _listeners = {};

  @override
  void initState() {
    super.initState();
    _syncListeners();
  }

  @override
  void didUpdateWidget(covariant UploadQueueToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncListeners();
  }

  @override
  void dispose() {
    for (final notifier in _listeners) {
      notifier.removeListener(_onStatusChanged);
    }
    _listeners.clear();
    super.dispose();
  }

  void _onStatusChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  /// 同步任务状态监听器，保证工具栏数量实时刷新
  void _syncListeners() {
    final Set<ValueNotifier<UploadStatus>> needed = {};
    for (final task in widget.tasks) {
      if (task != null) {
        needed.add(task.status);
      }
    }
    for (final notifier in _listeners.difference(needed)) {
      notifier.removeListener(_onStatusChanged);
    }
    for (final notifier in needed.difference(_listeners)) {
      notifier.addListener(_onStatusChanged);
    }
    _listeners
      ..clear()
      ..addAll(needed);
  }

  UploadStatus? _statusOf(UploadTask? task) {
    return task?.status.value;
  }

  int _count(bool Function(UploadStatus) predicate) {
    int total = 0;
    for (final task in widget.tasks) {
      final status = _statusOf(task);
      if (status == null) {
        continue;
      }
      if (predicate(status)) {
        total++;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final int uploadingCount = _count((s) => s == UploadStatus.uploading);
    final int queuedCount = _count((s) => s == UploadStatus.queued);
    final int pausedCount = _count((s) => s == UploadStatus.paused);
    final int completedCount = _count((s) => s == UploadStatus.completed);
    final int failedCount = _count((s) => s == UploadStatus.failed || s == UploadStatus.canceled);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).shadowColor.withValues(alpha: 0.08),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              _queueButton(
                context,
                icon: Icons.play_arrow_rounded,
                label: '开始',
                color: colorScheme.primary,
                enabled: true,
                onTap: widget.onStartAll,
              ),
              _queueButton(
                context,
                icon: Icons.pause_rounded,
                label: '暂停',
                color: Colors.orange,
                enabled: uploadingCount + queuedCount > 0,
                onTap: widget.onPauseAll,
              ),
              _queueButton(
                context,
                icon: Icons.play_circle_outline,
                label: '继续',
                color: Colors.green,
                enabled: pausedCount > 0,
                onTap: widget.onResumeAll,
              ),
              _queueButton(
                context,
                icon: Icons.cancel_outlined,
                label: '取消',
                color: Colors.red,
                enabled: uploadingCount + queuedCount > 0,
                onTap: widget.onCancelAll,
              ),
              _queueButton(
                context,
                icon: Icons.refresh_rounded,
                label: failedCount > 0 ? '重试失败($failedCount)' : '重试失败',
                color: Colors.blue,
                enabled: failedCount > 0,
                onTap: widget.onRetryFailed,
              ),
              _queueButton(
                context,
                icon: Icons.done_all,
                label: completedCount > 0 ? '清除完成($completedCount)' : '清除完成',
                color: colorScheme.tertiary,
                enabled: completedCount > 0,
                onTap: widget.onClearCompleted,
              ),
              _queueButton(
                context,
                icon: Icons.delete_outline,
                label: failedCount > 0 ? '清除失败($failedCount)' : '清除失败',
                color: Colors.blueGrey,
                enabled: failedCount > 0,
                onTap: widget.onClearFailed,
              ),
              _queueButton(
                context,
                icon: Icons.delete_sweep,
                label: '清空',
                color: Colors.redAccent,
                enabled: widget.tasks.isNotEmpty,
                onTap: widget.onClearAll,
              ),
            ],
          ),
          if (uploadingCount + queuedCount + pausedCount > 0) ...[
            const SizedBox(height: 6),
            Text(
              '进行中 ${uploadingCount + queuedCount} · 暂停 $pausedCount · 完成 $completedCount · 失败 $failedCount',
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _queueButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color effectiveColor =
        enabled ? color : colorScheme.onSurface.withValues(alpha: 0.35);

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: effectiveColor),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: effectiveColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
