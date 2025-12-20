import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/medication_repository.dart';
import '../widgets/animated_gradient_background.dart';
import '../widgets/color_picker_dialog.dart';
import '../theme/colors.dart';

class MedicationTrackerScreen extends StatefulWidget {
  const MedicationTrackerScreen({super.key});

  @override
  State<MedicationTrackerScreen> createState() =>
      _MedicationTrackerScreenState();
}

class _MedicationTrackerScreenState extends State<MedicationTrackerScreen> {
  final MedicationRepository _repo = MedicationRepository();
  List<Map<String, dynamic>> _medications = [];
  Map<String, dynamic> _todayStats = {};
  Map<String, dynamic> _adherenceStats = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final meds = await _repo.getMedications();
    final todayStats = await _repo.getTodayStats();
    final adherenceStats = await _repo.getAdherenceStats(7);

    if (mounted) {
      setState(() {
        _medications = meds;
        _todayStats = todayStats;
        _adherenceStats = adherenceStats;
      });
    }
  }

  Future<void> _toggleMedicationStatus(Map<String, dynamic> med) async {
    final today = DateTime.now();
    final currentStatus = await _repo.getMedicationStatusForDate(
      med['id'],
      today,
    );

    final newStatus = currentStatus == 'taken' ? 'pending' : 'taken';

    await _repo.logMedication(
      med['id'],
      today,
      newStatus,
      takenTime: newStatus == 'taken' ? DateTime.now() : null,
    );

    _loadData();
  }

  Future<void> _addMedication() async {
    final nameController = TextEditingController();
    final dosageController = TextEditingController();
    final timeController = TextEditingController();
    String frequency = 'Daily';
    String type = 'Pill';
    int color = 0xFFEF5350;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(
              'Add Medication',
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Medication Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.medication),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: dosageController,
                    decoration: const InputDecoration(
                      labelText: 'Dosage (e.g., 500mg)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.scale),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: timeController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Time',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.access_time),
                    ),
                    onTap: () async {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.now(),
                      );
                      if (time != null) {
                        timeController.text = time.format(context);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: type,
                    decoration: const InputDecoration(
                      labelText: 'Type',
                      border: OutlineInputBorder(),
                    ),
                    items:
                        [
                              'Pill',
                              'Capsule',
                              'Liquid',
                              'Injection',
                              'Drops',
                              'Inhaler',
                            ]
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                    onChanged: (val) => setDialogState(() => type = val!),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: frequency,
                    decoration: const InputDecoration(
                      labelText: 'Frequency',
                      border: OutlineInputBorder(),
                    ),
                    items: ['Daily', 'Weekly', 'As Needed']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (val) => setDialogState(() => frequency = val!),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () async {
                      await showDialog(
                        context: context,
                        builder: (context) => ColorPickerDialog(
                          selectedColor: color,
                          onColorSelected: (newColor) {
                            setDialogState(() => color = newColor);
                          },
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Color(color),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Text('Choose Color'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  if (nameController.text.isNotEmpty) {
                    await _repo.addMedication({
                      'name': nameController.text,
                      'dosage': dosageController.text,
                      'type': type,
                      'frequency': frequency,
                      'time': timeController.text,
                      'color': color,
                    });
                    if (mounted) {
                      Navigator.pop(context);
                      _loadData();
                    }
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteMedication(int id) async {
    await _repo.deleteMedication(id);
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final activeMeds = _todayStats['active'] ?? 0;
    final takenToday = _todayStats['taken'] ?? 0;
    final totalToday = _todayStats['total'] ?? 0;
    final adherence = _adherenceStats['adherence'] ?? 0;

    return Scaffold(
      body: Stack(
        children: [
          // Hero Image
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 300,
            child: Image.network(
              'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?q=80&w=3230&auto=format&fit=crop',
              fit: BoxFit.cover,
            ),
          ),

          // Content
          Positioned.fill(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: 240)),
                SliverToBoxAdapter(
                  child: Container(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.of(context).size.height - 240,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, -5),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      child: AnimatedGradientBackground(
                        isDarkTheme: isDark,
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Container(
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Header
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Medications",
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              fontFamily: GoogleFonts.poppins()
                                                  .fontFamily,
                                            ),
                                      ),
                                      Text(
                                        "Track your daily intake",
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.color
                                                  ?.withOpacity(0.7),
                                            ),
                                      ),
                                    ],
                                  ),
                                  IconButton(
                                    onPressed: _addMedication,
                                    icon: const Icon(
                                      Icons.add_circle_outline,
                                      size: 32,
                                    ),
                                    color: isDark
                                        ? AppColors.medication
                                        : AppColors.medicationLight,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 32),

                              // Stats Cards
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildStatCard(
                                      context,
                                      "Active",
                                      "$activeMeds",
                                      "Meds",
                                      Icons.medication_outlined,
                                      isDark,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildStatCard(
                                      context,
                                      "Today",
                                      "$takenToday/$totalToday",
                                      "Done",
                                      Icons.check_circle_outline,
                                      isDark,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildStatCard(
                                      context,
                                      "Adherence",
                                      "$adherence%",
                                      "7d avg",
                                      Icons.trending_up,
                                      isDark,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 32),

                              // Medication List
                              if (_medications.isEmpty)
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 60),
                                    child: Column(
                                      children: [
                                        Icon(
                                          Icons.medication_outlined,
                                          size: 64,
                                          color: Colors.grey.withOpacity(0.5),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          "No medications added yet",
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyLarge
                                              ?.copyWith(color: Colors.grey),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          "Tap + to add your first medication",
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                _buildMedicationList(context, isDark),

                              const SizedBox(height: 100),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Back Button
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 16,
            child: CircleAvatar(
              backgroundColor: Colors.black26,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    String unit,
    IconData icon,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: isDark ? AppColors.medication : AppColors.medicationLight,
            size: 24,
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          Text(
            "$label ($unit)",
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicationList(BuildContext context, bool isDark) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: Future.wait(
        _medications.map((med) async {
          final status = await _repo.getMedicationStatusForDate(
            med['id'],
            DateTime.now(),
          );
          return {...med, 'status': status ?? 'pending'};
        }),
      ),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final medications = snapshot.data!;

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: medications.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final med = medications[index];
            final isTaken = med['status'] == 'taken';

            return Dismissible(
              key: Key(med['id'].toString()),
              background: Container(
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                child: const Icon(Icons.delete, color: Colors.white),
              ),
              direction: DismissDirection.endToStart,
              onDismissed: (direction) {
                _deleteMedication(med['id']);
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isTaken
                        ? Color(med['color'] as int).withOpacity(0.5)
                        : Colors.white.withOpacity(0.2),
                    width: isTaken ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    // Checkbox
                    GestureDetector(
                      onTap: () => _toggleMedicationStatus(med),
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: isTaken
                              ? Color(med['color'] as int)
                              : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Color(med['color'] as int),
                            width: 2,
                          ),
                        ),
                        child: isTaken
                            ? const Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Icon
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Color(med['color'] as int).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.medication,
                        color: Color(med['color'] as int),
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            med['name'],
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  decoration: isTaken
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: isTaken
                                      ? Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.color
                                            ?.withOpacity(0.5)
                                      : null,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${med['dosage']} • ${med['type']} • ${med['frequency']}",
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.color
                                      ?.withOpacity(0.7),
                                ),
                          ),
                        ],
                      ),
                    ),

                    // Time
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          med['time'],
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? AppColors.medication
                                    : AppColors.medicationLight,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn().slideX(),
            );
          },
        );
      },
    );
  }
}
