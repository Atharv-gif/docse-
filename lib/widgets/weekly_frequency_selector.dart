import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class WeeklyFrequencySelector extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  final Function(Map<String, dynamic>) onChanged;

  const WeeklyFrequencySelector({
    super.key,
    this.initialData,
    required this.onChanged,
  });

  @override
  State<WeeklyFrequencySelector> createState() =>
      _WeeklyFrequencySelectorState();
}

class _WeeklyFrequencySelectorState extends State<WeeklyFrequencySelector> {
  Map<String, List<TimeOfDay>> dayTimes = {};

  final List<String> weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null && widget.initialData!['days'] != null) {
      final daysData = Map<String, dynamic>.from(
        widget.initialData!['days'] as Map,
      );
      dayTimes = daysData.map((key, value) {
        final times = (value as List<dynamic>)
            .map((t) => _parseTime(t as String))
            .toList();
        return MapEntry(key, times);
      });
    }
    // Don't call _notifyChange() here to avoid setState during build
  }

  TimeOfDay _parseTime(String timeStr) {
    final parts = timeStr.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  void _notifyChange() {
    final data = dayTimes.map((day, times) {
      return MapEntry(day.toLowerCase(), times.map(_formatTime).toList());
    });
    widget.onChanged({'days': data});
  }

  void _toggleDay(String day) {
    setState(() {
      if (dayTimes.containsKey(day)) {
        dayTimes.remove(day);
      } else {
        dayTimes[day] = [TimeOfDay(hour: 8, minute: 0)];
      }
      _notifyChange();
    });
  }

  Future<void> _selectTime(String day, int index) async {
    final time = await showTimePicker(
      context: context,
      initialTime: dayTimes[day]![index],
    );
    if (time != null) {
      setState(() {
        dayTimes[day]![index] = time;
        _notifyChange();
      });
    }
  }

  void _addTime(String day) {
    setState(() {
      dayTimes[day]!.add(TimeOfDay(hour: 20, minute: 0));
      _notifyChange();
    });
  }

  void _removeTime(String day, int index) {
    setState(() {
      dayTimes[day]!.removeAt(index);
      if (dayTimes[day]!.isEmpty) {
        dayTimes.remove(day);
      }
      _notifyChange();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? Colors.white.withOpacity(0.05) : Colors.white;
    final borderColor = isDark ? Colors.white10 : Colors.grey.shade200;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Repeat on',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: weekdays.map((day) {
                  final isSelected = dayTimes.containsKey(day);
                  return _buildDayToggle(day, isSelected, isDark);
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (dayTimes.isNotEmpty) ...[
          Text(
            'Schedule',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),
        ],
        ...dayTimes.entries.map((entry) {
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entry.key,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () => _addTime(entry.key),
                      color: Theme.of(context).primaryColor,
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),
                ...List.generate(entry.value.length, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectTime(entry.key, index),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: (isDark ? Colors.white : Colors.grey)
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.access_time_filled,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    entry.value[index].format(context),
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (entry.value.length > 1) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              color: Colors.redAccent,
                            ),
                            onPressed: () => _removeTime(entry.key, index),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  Widget _buildDayToggle(String day, bool isSelected, bool isDark) {
    final color = isSelected
        ? Theme.of(context).primaryColor
        : (isDark
              ? Colors.white.withOpacity(0.1)
              : Colors.grey.withOpacity(0.2));
    final textColor = isSelected
        ? Colors.white
        : (isDark ? Colors.white70 : Colors.black87);

    return GestureDetector(
      onTap: () => _toggleDay(day),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Theme.of(context).primaryColor.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          day.substring(0, 1),
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
