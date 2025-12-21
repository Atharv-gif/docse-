import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MonthlyFrequencySelector extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  final Function(Map<String, dynamic>) onChanged;

  const MonthlyFrequencySelector({
    super.key,
    this.initialData,
    required this.onChanged,
  });

  @override
  State<MonthlyFrequencySelector> createState() =>
      _MonthlyFrequencySelectorState();
}

class _MonthlyFrequencySelectorState extends State<MonthlyFrequencySelector> {
  Map<int, List<TimeOfDay>> dateTimes = {};

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null && widget.initialData!['dates'] != null) {
      final datesData = Map<String, dynamic>.from(
        widget.initialData!['dates'] as Map,
      );
      dateTimes = datesData.map((key, value) {
        final times = (value as List<dynamic>)
            .map((t) => _parseTime(t as String))
            .toList();
        return MapEntry(int.parse(key), times);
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
    final data = dateTimes.map((date, times) {
      return MapEntry(date.toString(), times.map(_formatTime).toList());
    });
    widget.onChanged({'dates': data});
  }

  void _toggleDate(int date) {
    setState(() {
      if (dateTimes.containsKey(date)) {
        dateTimes.remove(date);
      } else {
        dateTimes[date] = [TimeOfDay(hour: 8, minute: 0)];
      }
      _notifyChange();
    });
  }

  Future<void> _selectTime(int date, int index) async {
    final time = await showTimePicker(
      context: context,
      initialTime: dateTimes[date]![index],
    );
    if (time != null) {
      setState(() {
        dateTimes[date]![index] = time;
        _notifyChange();
      });
    }
  }

  void _addTime(int date) {
    setState(() {
      dateTimes[date]!.add(TimeOfDay(hour: 20, minute: 0));
      _notifyChange();
    });
  }

  void _removeTime(int date, int index) {
    setState(() {
      dateTimes[date]!.removeAt(index);
      if (dateTimes[date]!.isEmpty) {
        dateTimes.remove(date);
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
                'Select dates',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1,
                ),
                itemCount: 31,
                itemBuilder: (context, index) {
                  final date = index + 1;
                  final isSelected = dateTimes.containsKey(date);

                  return GestureDetector(
                    onTap: () => _toggleDate(date),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).primaryColor
                            : Colors.transparent,
                        border: Border.all(
                          color: isSelected
                              ? Theme.of(context).primaryColor
                              : (isDark
                                    ? Colors.white24
                                    : Colors.grey.shade300),
                        ),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: Theme.of(
                                    context,
                                  ).primaryColor.withOpacity(0.4),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          '$date',
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : (isDark ? Colors.white70 : Colors.black87),
                            fontWeight: isSelected ? FontWeight.bold : null,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (dateTimes.isNotEmpty) ...[
          Text(
            'Schedule',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),
        ],
        ...(dateTimes.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
            .map((entry) {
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
                          'Day ${entry.key}',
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
            }),
      ],
    );
  }
}
