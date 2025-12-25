import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import '../services/medication_repository.dart';
import '../widgets/animated_gradient_background.dart';
import '../widgets/daily_frequency_selector.dart';
import '../widgets/weekly_frequency_selector.dart';
import '../widgets/monthly_frequency_selector.dart';
import '../theme/colors.dart';

class AddMedicationScreen extends StatefulWidget {
  final Map<String, dynamic>? medication;

  const AddMedicationScreen({super.key, this.medication});

  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final MedicationRepository _repo = MedicationRepository();

  late TextEditingController nameController;
  late TextEditingController dosageController;

  String frequencyType = 'Daily';
  String medicationType = 'Pill';
  int color = 0xFFEF5350;
  Map<String, dynamic> frequencyData = {
    'times_per_day': 1,
    'times': ['08:00'],
  };

  final List<Map<String, dynamic>> _medicationTypes = [
    {'name': 'Pill', 'icon': Icons.circle},
    {'name': 'Capsule', 'icon': Icons.medication},
    {'name': 'Liquid', 'icon': Icons.water_drop},
    {'name': 'Injection', 'icon': Icons.vaccines},
    {'name': 'Drops', 'icon': Icons.opacity},
    {'name': 'Inhaler', 'icon': Icons.air},
  ];

  final List<int> _colors = [
    0xFFEF5350, // Red
    0xFFAB47BC, // Purple
    0xFF5C6BC0, // Indigo
    0xFF42A5F5, // Blue
    0xFF26A69A, // Teal
    0xFF66BB6A, // Green
    0xFFFFA726, // Orange
    0xFF8D6E63, // Brown
    0xFF78909C, // Blue Grey
  ];

  @override
  void initState() {
    super.initState();
    _initData();
  }

  void _initData() {
    if (widget.medication != null) {
      final med = widget.medication!;
      nameController = TextEditingController(text: med['name']);
      dosageController = TextEditingController(text: med['dosage']);
      medicationType = med['type'];
      frequencyType = med['frequency'];
      color = med['color'];

      if (med['frequency_data'] != null) {
        try {
          final fullData = jsonDecode(med['frequency_data']);
          if (fullData[frequencyType.toLowerCase()] != null) {
            frequencyData = Map<String, dynamic>.from(
              fullData[frequencyType.toLowerCase()],
            );
          }
        } catch (e) {
          debugPrint('Error parsing frequency data: $e');
        }
      }
    } else {
      nameController = TextEditingController();
      dosageController = TextEditingController();
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    dosageController.dispose();
    super.dispose();
  }

  Future<void> _saveMedication() async {
    if (nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter medication name')),
      );
      return;
    }

    // Build frequency data
    final fullFrequencyData = {
      'type': frequencyType.toLowerCase(),
      frequencyType.toLowerCase(): frequencyData,
    };

    // Get primary time for display
    String primaryTime = '08:00';
    if (frequencyType == 'Daily' && frequencyData['times'] != null) {
      final times = frequencyData['times'] as List<dynamic>;
      if (times.isNotEmpty) primaryTime = times[0];
    } else if (frequencyType == 'Weekly' && frequencyData['days'] != null) {
      final days = frequencyData['days'] as Map<String, dynamic>;
      if (days.isNotEmpty) {
        final firstDay = days.values.first as List<dynamic>;
        if (firstDay.isNotEmpty) primaryTime = firstDay[0];
      }
    } else if (frequencyType == 'Monthly' && frequencyData['dates'] != null) {
      final dates = frequencyData['dates'] as Map<String, dynamic>;
      if (dates.isNotEmpty) {
        final firstDate = dates.values.first as List<dynamic>;
        if (firstDate.isNotEmpty) primaryTime = firstDate[0];
      }
    }

    final medData = {
      'name': nameController.text,
      'dosage': dosageController.text,
      'type': medicationType,
      'frequency': frequencyType,
      'time': primaryTime,
      'color': color,
      'frequency_data': jsonEncode(fullFrequencyData),
    };

    if (widget.medication != null) {
      await _repo.updateMedication({
        ...medData,
        'id': widget.medication!['id'],
      });
    } else {
      await _repo.addMedication(medData);
    }

    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // Hero Image
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 250,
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
                const SliverToBoxAdapter(child: SizedBox(height: 180)),
                SliverToBoxAdapter(
                  child: Container(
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

                              // Title
                              Text(
                                widget.medication != null
                                    ? 'Edit Medication'
                                    : 'New Medication',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontFamily:
                                          GoogleFonts.poppins().fontFamily,
                                    ),
                              ),
                              const SizedBox(height: 32),

                              // Name Input
                              _buildSectionTitle('Medication Details'),
                              const SizedBox(height: 16),
                              _buildGlassContainer(
                                context,
                                child: TextField(
                                  controller: nameController,
                                  decoration: _buildInputDecoration(
                                    context,
                                    'Name',
                                    Icons.medication_outlined,
                                    isDark,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              _buildGlassContainer(
                                context,
                                child: TextField(
                                  controller: dosageController,
                                  decoration: _buildInputDecoration(
                                    context,
                                    'Dosage (e.g. 500mg)',
                                    Icons.scale_outlined,
                                    isDark,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 32),

                              // Type Selector
                              _buildSectionTitle('Type'),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 100,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _medicationTypes.length,
                                  separatorBuilder: (c, i) =>
                                      const SizedBox(width: 12),
                                  itemBuilder: (context, index) {
                                    final type = _medicationTypes[index];
                                    final isSelected =
                                        medicationType == type['name'];
                                    return _buildTypeSelector(
                                      type['name'] as String,
                                      type['icon'] as IconData,
                                      isSelected,
                                      isDark,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 32),

                              // Color Selector
                              _buildSectionTitle('Color Code'),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: _colors
                                    .map((c) => _buildColorSelector(c))
                                    .toList(),
                              ),
                              const SizedBox(height: 32),

                              // Frequency
                              _buildSectionTitle('Schedule'),
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.black26
                                      : Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.all(4),
                                child: Row(
                                  children: ['Daily', 'Weekly', 'Monthly'].map((
                                    f,
                                  ) {
                                    final isSelected = frequencyType == f;
                                    return Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            frequencyType = f;
                                            // Reset default data based on type
                                            if (f == 'Daily') {
                                              frequencyData = {
                                                'times_per_day': 1,
                                                'times': ['08:00'],
                                              };
                                            } else if (f == 'Weekly') {
                                              frequencyData = {
                                                'days': <String, dynamic>{},
                                              };
                                            } else if (f == 'Monthly') {
                                              frequencyData = {
                                                'dates': <String, dynamic>{},
                                              };
                                            }
                                          });
                                        },
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? Theme.of(context).cardColor
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            boxShadow: isSelected
                                                ? [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withOpacity(0.05),
                                                      blurRadius: 4,
                                                      offset: const Offset(
                                                        0,
                                                        2,
                                                      ),
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            f,
                                            style: TextStyle(
                                              fontWeight: isSelected
                                                  ? FontWeight.bold
                                                  : FontWeight.w500,
                                              color: isSelected
                                                  ? (isDark
                                                        ? Colors.white
                                                        : Colors.black)
                                                  : Colors.grey,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Frequency Specific Selector
                              _buildFrequencyContent(isDark),

                              const SizedBox(height: 40),

                              // Save Button
                              SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: FilledButton(
                                  onPressed: _saveMedication,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: isDark
                                        ? AppColors.medication
                                        : AppColors.medicationLight,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: const Text(
                                    'Save Medication',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 40),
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600),
    );
  }

  InputDecoration _buildInputDecoration(
    BuildContext context,
    String label,
    IconData icon,
    bool isDark,
  ) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    );
  }

  Widget _buildTypeSelector(
    String name,
    IconData icon,
    bool isSelected,
    bool isDark,
  ) {
    final selectedColor = isDark
        ? AppColors.medication
        : AppColors.medicationLight;
    return GestureDetector(
      onTap: () => setState(() => medicationType = name),
      child: _buildGlassContainer(
        context,
        borderRadius: BorderRadius.circular(16),
        padding: const EdgeInsets.symmetric(vertical: 12),
        isSelected: isSelected,
        selectedColor: selectedColor,
        child: SizedBox(
          width: 80,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? selectedColor : Colors.grey,
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                name,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? selectedColor : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGlassContainer(
    BuildContext context, {
    required Widget child,
    BorderRadius? borderRadius,
    EdgeInsets? padding,
    bool isSelected = false,
    Color? selectedColor,
  }) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: isSelected
                ? selectedColor?.withOpacity(0.2)
                : (Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.white.withOpacity(0.4)),
            borderRadius: borderRadius ?? BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? (selectedColor ?? Colors.white)
                  : Colors.white.withOpacity(0.2),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildColorSelector(int colorValue) {
    final isSelected = color == colorValue;
    return GestureDetector(
      onTap: () => setState(() => color = colorValue),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Color(colorValue),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(colorValue).withOpacity(0.4),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
          border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
        ),
        child: isSelected ? const Icon(Icons.check, color: Colors.white) : null,
      ),
    );
  }

  Widget _buildFrequencyContent(bool isDark) {
    if (frequencyType == 'Daily') {
      return DailyFrequencySelector(
        initialData: frequencyData,
        onChanged: (data) => setState(() => frequencyData = data),
      );
    } else if (frequencyType == 'Weekly') {
      return WeeklyFrequencySelector(
        initialData: frequencyData,
        onChanged: (data) => setState(() => frequencyData = data),
      );
    } else {
      return MonthlyFrequencySelector(
        initialData: frequencyData,
        onChanged: (data) => setState(() => frequencyData = data),
      );
    }
  }
}
