import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'main.dart';
import 'storage.dart';
import 'notification.dart';

class EventDetailScreen extends StatefulWidget {
  final AppEvent event;
  const EventDetailScreen({super.key, required this.event});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _placeCtrl;
  late TextEditingController _noteCtrl;
  late DateTime _date;
  late TimeOfDay _time;
  late EventAlertMode _alertMode;
  late bool _customAlarm;
  late Set<int> _customAlarmOffsets;
  late bool _recurring;
  late RecurrenceType _recurrenceType;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _nameCtrl = TextEditingController(text: e.name);
    _placeCtrl = TextEditingController(text: e.place);
    _noteCtrl = TextEditingController(text: e.note);
    _date = e.dateTime;
    _time = TimeOfDay(hour: e.dateTime.hour, minute: e.dateTime.minute);
    _alertMode = e.alertMode;
    _customAlarm = e.customAlarm;
    _customAlarmOffsets = Set.from(e.customAlarmOffsets);
    _recurring = e.recurring;
    _recurrenceType = e.recurrenceType;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _placeCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (context, child) => Localizations.override(
        context: context,
        locale: const Locale('en', 'US'),
        delegates: const [MondayFirstLocalizationsDelegate()],
        child: Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(primary: AppColors.brown),
          ),
          child: child!,
        ),
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 0, minute: 0),
      initialEntryMode: TimePickerEntryMode.input,
      emptyInitialInput: true,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(primary: AppColors.brown),
          ),
          child: child!,
        ),
      ),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    final dt = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    final updated = AppEvent(
      name: _nameCtrl.text.trim().toLowerCase(),
      place: _placeCtrl.text.trim().toLowerCase(),
      note: _noteCtrl.text.trim().toLowerCase(),
      dateTime: dt,
      alertMode: _alertMode,
      customAlarm: _customAlarm,
      customAlarmOffsets: _customAlarmOffsets.toList(),
      recurring: _recurring,
      recurrenceType: _recurrenceType,
    );
    final all = await StorageService.loadEvents();
    final idx = all.indexWhere(
      (e) => e.name == widget.event.name && e.dateTime == widget.event.dateTime,
    );
    if (idx != -1) {
      all[idx] = updated;
    } else {
      all.add(updated);
    }
    await StorageService.saveEvents(all);
    await NotificationService.scheduleForEvent(updated);
    print("################");
    if (mounted) Navigator.pop(context, updated);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.brown,
        title: const Text(
          'delete event?',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'PixelifySans',
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'cancel',
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontFamily: 'PixelifySans',
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'delete',
              style: TextStyle(color: Colors.white, fontFamily: 'PixelifySans'),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await NotificationService.cancelForEvent(widget.event);
    final all = await StorageService.loadEvents();
    all.removeWhere(
      (e) => e.name == widget.event.name && e.dateTime == widget.event.dateTime,
    );
    await StorageService.saveEvents(all);
    if (mounted) Navigator.pop(context, null);
  }

  String _fmtDate() =>
      '${_date.day.toString().padLeft(2, '0')}.${_date.month.toString().padLeft(2, '0')}.${_date.year}';

  String _fmtTime() =>
      '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

  Widget _field(TextEditingController ctrl, String hint, {bool big = false}) {
    return TextField(
      controller: ctrl,
      style: TextStyle(
        color: Colors.white,
        fontSize: big ? 17 : 13,
        fontWeight: big ? FontWeight.w500 : FontWeight.w400,
        fontFamily: 'PixelifySans',
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: Colors.white.withOpacity(0.22),
          fontSize: big ? 17 : 13,
          fontFamily: 'PixelifySans',
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.white.withOpacity(0.25)),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.white.withOpacity(0.6)),
        ),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
      ),
    );
  }

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontFamily: 'PixelifySans',
            ),
          ),
          GestureDetector(
            onTap: () => onChanged(!value),
            child: Container(
              width: 30,
              height: 16,
              decoration: BoxDecoration(
                color: value ? Colors.white : Colors.transparent,
                border: value
                    ? null
                    : Border.all(
                        color: Colors.white.withOpacity(0.35),
                        width: 2,
                      ),
              ),
              child: Align(
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.all(1),
                  color: value
                      ? AppColors.brown
                      : Colors.white.withOpacity(0.35),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _alertModeRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'alert',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontFamily: 'PixelifySans',
            ),
          ),
          Row(
            children: EventAlertMode.values.map((mode) {
              final selected = _alertMode == mode;
              return GestureDetector(
                onTap: () => setState(() => _alertMode = mode),
                child: Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : Colors.transparent,
                    border: Border.all(
                      color: selected
                          ? Colors.white
                          : Colors.white.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    mode.label,
                    style: TextStyle(
                      color: selected ? AppColors.brown : Colors.white,
                      fontSize: 10,
                      fontFamily: 'PixelifySans',
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _divider() =>
      Divider(color: Colors.white.withOpacity(0.12), thickness: 1);

  Future<void> _pickCustomOffset() async {
    const units = ['min', 'hours', 'days'];
    const unitMinutes = [1, 60, 1440];
    int unitIndex = 0;
    final valueCtrl = TextEditingController();
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            color: const Color(0xFF1C0A00),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CupertinoButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'cancel',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontFamily: 'PixelifySans',
                          fontSize: 13,
                        ),
                      ),
                    ),
                    CupertinoButton(
                      onPressed: () {
                        final value = int.tryParse(valueCtrl.text) ?? 0;
                        if (value > 0) {
                          final minutes = value * unitMinutes[unitIndex];
                          setState(() => _customAlarmOffsets.add(minutes));
                        }
                        Navigator.pop(context);
                      },
                      child: const Text(
                        'done',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'PixelifySans',
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 70,
                        child: CupertinoTextField(
                          controller: valueCtrl,
                          autofocus: true,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          placeholder: '0',
                          placeholderStyle: TextStyle(
                            color: Colors.white.withOpacity(0.25),
                            fontFamily: 'PixelifySans',
                            fontSize: 20,
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'PixelifySans',
                            fontSize: 20,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: Colors.white.withOpacity(0.4),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: List.generate(units.length, (i) {
                            final selected = unitIndex == i;
                            return GestureDetector(
                              onTap: () =>
                                  setModalState(() => unitIndex = i),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? Colors.white
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: selected
                                        ? Colors.white
                                        : Colors.white.withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  units[i],
                                  style: TextStyle(
                                    color: selected
                                        ? AppColors.brown
                                        : Colors.white,
                                    fontSize: 12,
                                    fontFamily: 'PixelifySans',
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _offsetChip(int offset, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          border: Border.all(
            color: selected ? Colors.white : Colors.white.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Text(
          AlarmOffset.label(offset),
          style: TextStyle(
            color: selected ? AppColors.brown : Colors.white,
            fontSize: 11,
            fontFamily: 'PixelifySans',
          ),
        ),
      ),
    );
  }

  Widget _addCustomOffsetChip() {
    return GestureDetector(
      onTap: _pickCustomOffset,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
        ),
        child: Text(
          '+ custom',
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 11,
            fontFamily: 'PixelifySans',
          ),
        ),
      ),
    );
  }

  Widget _customAlarmPanel() {
    final customOffsets =
        _customAlarmOffsets.where((o) => !AlarmOffset.all.contains(o)).toList()
          ..sort();
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: _customAlarm
          ? Container(
              margin: const EdgeInsets.only(top: 6, bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'remind me',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 10,
                      fontFamily: 'PixelifySans',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ...AlarmOffset.all.map((offset) {
                        final selected = _customAlarmOffsets.contains(offset);
                        return _offsetChip(
                          offset,
                          selected,
                          () => setState(() {
                            selected
                                ? _customAlarmOffsets.remove(offset)
                                : _customAlarmOffsets.add(offset);
                          }),
                        );
                      }),
                      ...customOffsets.map(
                        (offset) => _offsetChip(
                          offset,
                          true,
                          () => setState(() => _customAlarmOffsets.remove(offset)),
                        ),
                      ),
                      _addCustomOffsetChip(),
                    ],
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  String _ordinal(int n) {
    if (n >= 11 && n <= 13) return '${n}th';
    switch (n % 10) {
      case 1:
        return '${n}st';
      case 2:
        return '${n}nd';
      case 3:
        return '${n}rd';
      default:
        return '${n}th';
    }
  }

  String _recurrenceDescription() {
    const weekdays = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];
    final time = _fmtTime();
    if (_recurrenceType == RecurrenceType.weekly) {
      return 'repeats every ${weekdays[_date.weekday - 1]} at $time';
    }
    return 'repeats on the ${_ordinal(_date.day)} of every month at $time';
  }

  Widget _recurringPanel() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: _recurring
          ? Container(
              margin: const EdgeInsets.only(top: 6, bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'repeat',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 10,
                      fontFamily: 'PixelifySans',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: RecurrenceType.values.map((type) {
                      final selected = _recurrenceType == type;
                      return GestureDetector(
                        onTap: () => setState(() => _recurrenceType = type),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? Colors.white : Colors.transparent,
                            border: Border.all(
                              color: selected
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            type.label,
                            style: TextStyle(
                              color: selected ? AppColors.brown : Colors.white,
                              fontSize: 11,
                              fontFamily: 'PixelifySans',
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _recurrenceDescription(),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 10,
                      fontFamily: 'PixelifySans',
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.brown,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Text(
                      '<',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontFamily: 'PixelifySans',
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _delete,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: Text(
                            'delete',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.45),
                              fontSize: 12,
                              fontFamily: 'PixelifySans',
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _save,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          color: Colors.white,
                          child: const Text(
                            'save',
                            style: TextStyle(
                              color: AppColors.brown,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'PixelifySans',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field(_nameCtrl, 'event name...', big: true),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: _pickDate,
                            child: AbsorbPointer(
                              child: TextField(
                                controller: TextEditingController(
                                  text: _fmtDate(),
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontFamily: 'PixelifySans',
                                ),
                                decoration: InputDecoration(
                                  hintText: 'date',
                                  hintStyle: TextStyle(
                                    color: Colors.white.withOpacity(0.22),
                                    fontFamily: 'PixelifySans',
                                  ),
                                  enabledBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Colors.white.withOpacity(0.25),
                                    ),
                                  ),
                                  focusedBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Colors.white.withOpacity(0.6),
                                    ),
                                  ),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: GestureDetector(
                            onTap: _pickTime,
                            child: AbsorbPointer(
                              child: TextField(
                                controller: TextEditingController(
                                  text: _fmtTime(),
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontFamily: 'PixelifySans',
                                ),
                                decoration: InputDecoration(
                                  hintText: 'time',
                                  hintStyle: TextStyle(
                                    color: Colors.white.withOpacity(0.22),
                                    fontFamily: 'PixelifySans',
                                  ),
                                  enabledBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Colors.white.withOpacity(0.25),
                                    ),
                                  ),
                                  focusedBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Colors.white.withOpacity(0.6),
                                    ),
                                  ),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _field(_placeCtrl, 'place...'),
                    const SizedBox(height: 12),
                    _field(_noteCtrl, 'note...'),
                    const SizedBox(height: 16),
                    _divider(),
                    _alertModeRow(),
                    _divider(),
                    _toggle(
                      'custom offsets',
                      _customAlarm,
                      (v) => setState(() => _customAlarm = v),
                    ),
                    _customAlarmPanel(),
                    _divider(),
                    _toggle(
                      'recurring',
                      _recurring,
                      (v) => setState(() => _recurring = v),
                    ),
                    _recurringPanel(),
                    _divider(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
