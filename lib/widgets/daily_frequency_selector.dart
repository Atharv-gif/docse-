import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DailyFrequencySelector extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  final Function(Map<String, dynamic>) onChanged;

  const DailyFrequencySelector({
    super.key,
    this.initialData,
    required this.onChanged,
  });

  @override
  State<DailyFrequencySelector> createState() => _DailyFrequencySelectorState();
}

class _DailyFrequencySelectorState extends State<DailyFrequencySelector> {
  int timesPerDay = 1;
  List<TimeOfDay> times = [TimeOfDay(hour: 8, minute: 0)];

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      timesPerDay = widget.initialData!['times_per_day'] as int;
      times = (widget.initialData!['times'] as List<dynamic>)
          .map((t) => _parseTime(t as String))
          .toList();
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
    widget.onChanged({
      'times_per_day': timesPerDay,
      'times': times.map(_formatTime).toList(),
    });
  }

  void _updateTimesPerDay(int newValue) {
    setState(() {
      timesPerDay = newValue;
      if (times.length < timesPerDay) {
        // Add more times
        while (times.length < timesPerDay) {
          final lastTime = times.last;
          times.add(
            TimeOfDay(hour: (lastTime.hour + 4) % 24, minute: lastTime.minute),
          );
        }
      } else if (times.length > timesPerDay) {
        // Remove extra times
        times = times.sublist(0, timesPerDay);
      }
      _notifyChange();
    });
  }

  Future<void> _selectTime(int index) async {
    final time = await showTimePicker(
      context: context,
      initialTime: times[index],
    );
    if (time != null) {
      setState(() {
        times[index] = time;
        times.sort((a, b) {
          final aMinutes = a.hour * 60 + a.minute;
          final bMinutes = b.hour * 60 + b.minute;
          return aMinutes.compareTo(bMinutes);
        });
        _notifyChange();
      });
    }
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
                'Frequency per day',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildCounterButton(Icons.remove, () {
                    if (timesPerDay > 1) _updateTimesPerDay(timesPerDay - 1);
                  }, isDark),
                  const SizedBox(width: 24),
                  Text(
                    "$timesPerDay",
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 24),
                  _buildCounterButton(Icons.add, () {
                    if (timesPerDay < 12) _updateTimesPerDay(timesPerDay + 1);
                  }, isDark),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Timings',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 12),
        ...List.generate(timesPerDay, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => _selectTime(index),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 20,
                ),
                decoration: BoxDecoration(
                  color: cardColor,
                  border: Border.all(color: borderColor),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: (isDark ? Colors.white : Colors.black)
                                .withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.access_time_filled,
                            size: 20,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          'Dose ${index + 1}',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      times[index].format(context),
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? Colors.white
                            : Theme.of(context).primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCounterButton(IconData icon, VoidCallback onTap, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.1)
            : Colors.grey.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon),
        onPressed: onTap,
        color: isDark ? Colors.white : Colors.black,
      ),
    );
  }
}
