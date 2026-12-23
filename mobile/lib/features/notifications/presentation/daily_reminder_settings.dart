import 'package:flutter/material.dart';

typedef DailyReminderTimePicker = Future<TimeOfDay?> Function(
  BuildContext context,
  TimeOfDay initialTime,
);

class DailyReminderSettings extends StatefulWidget {
  const DailyReminderSettings({
    super.key,
    required this.enabled,
    required this.time,
    required this.saving,
    required this.error,
    required this.onEnabledChanged,
    required this.onTimeChanged,
    this.timePicker,
  });

  final bool enabled;
  final String time;
  final bool saving;
  final String? error;
  final Future<void> Function(bool enabled) onEnabledChanged;
  final Future<void> Function(TimeOfDay time) onTimeChanged;
  final DailyReminderTimePicker? timePicker;

  @override
  State<DailyReminderSettings> createState() => _DailyReminderSettingsState();
}

class _DailyReminderSettingsState extends State<DailyReminderSettings> {
  @override
  Widget build(BuildContext context) {
    final parts = widget.time.split(':');
    final formattedTime =
        '${parts.first.padLeft(2, '0')}.${parts.last.padLeft(2, '0')}';

    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.alarm_outlined),
          title: const Text('Pengingat harian'),
          value: widget.enabled,
          onChanged: widget.saving ? null : widget.onEnabledChanged,
        ),
        ListTile(
          enabled: widget.enabled && !widget.saving,
          leading: const Icon(Icons.schedule_outlined),
          title: const Text('Jam pengingat'),
          subtitle: Text(formattedTime),
          trailing: widget.saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.edit_outlined),
          onTap: widget.enabled && !widget.saving ? _selectTime : null,
        ),
        if (widget.error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _selectTime() async {
    final parts = widget.time.split(':');
    final initialTime = TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
    final selectedTime =
        await (widget.timePicker?.call(context, initialTime) ??
            showTimePicker(
              context: context,
              initialTime: initialTime,
              helpText: 'Atur jam pengingat',
              cancelText: 'Batal',
              confirmText: 'Simpan',
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(alwaysUse24HourFormat: true),
                child: child!,
              ),
            ));
    if (selectedTime == null || !mounted) {
      return;
    }
    await widget.onTimeChanged(selectedTime);
  }
}

String dailyReminderTimeForApi(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';
