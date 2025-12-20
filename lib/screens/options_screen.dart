import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:ui';
import '../theme/text_styles.dart';
import '../theme/colors.dart';
import '../services/database_helper.dart';
import '../services/cycle_repository.dart';
import '../services/menstrual_calculator.dart';

class OptionsScreen extends StatefulWidget {
  final ValueNotifier<ThemeMode> themeNotifier;

  const OptionsScreen({super.key, required this.themeNotifier});

  @override
  State<OptionsScreen> createState() => _OptionsScreenState();
}

class _OptionsScreenState extends State<OptionsScreen> {
  final _nameController = TextEditingController();
  final _heightController = TextEditingController();
  final _feetController = TextEditingController();
  final _inchesController = TextEditingController();
  final _cycleLengthController = TextEditingController();
  final _bleedingLengthController = TextEditingController();

  final _cycleRepo = CycleRepository();

  DateTime? _selectedDob;
  String _selectedSex = 'Male'; // Default
  bool _isCm = true;
  Map<String, dynamic>? _calculatedCycleInfo;
  Map<String, dynamic>? _calculatedBleedingInfo;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _heightController.dispose();
    _feetController.dispose();
    _inchesController.dispose();
    _cycleLengthController.dispose();
    _bleedingLengthController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final db = DatabaseHelper.instance;
    final name = await db.getUserName();
    final dob = await db.getUserDob();
    final sex = await db.getUserSex();
    final height = await db.getUserHeight();

    if (mounted) {
      setState(() {
        if (name != null) _nameController.text = name;
        if (dob != null) _selectedDob = dob;
        if (sex != null) _selectedSex = sex;
        if (height != null) {
          _updateControllersFromCm(height);
        }
      });

      // Load Menstrual Settings
      // Load Menstrual Settings
      final manualCycleLen = await _cycleRepo
          .getCycleLength(); // Method exists in Repo? Yes.
      final cycles = await _cycleRepo.getCycles();
      final calculatedParams =
          MenstrualCycleCalculator.calculateAverageCycleLength(cycles);

      _calculatedCycleInfo = {
        'average': calculatedParams,
        'count': cycles.length, // Total cycles for context, or we could filter
      };

      final calculatedBleedingParams =
          MenstrualCycleCalculator.calculateAverageBleedingLength(cycles);
      _calculatedBleedingInfo = {
        'average': calculatedBleedingParams,
        'count': cycles
            .where((c) => c['end_date'] != null)
            .length, // Count cycles with end date
      };

      final bleedLen = await _cycleRepo.getBleedingLength();
      if (mounted) {
        setState(() {
          // If manual is set, use it. Else use calculated.
          _cycleLengthController.text = (manualCycleLen ?? calculatedParams)
              .toString();
          _bleedingLengthController.text = bleedLen.toString();
        });
      }
    }
  }

  void _updateControllersFromCm(double cm) {
    _heightController.text = cm.toStringAsFixed(1);

    final inchesTotal = cm / 2.54;
    final feet = (inchesTotal / 12).floor();
    final inches = (inchesTotal % 12).round();
    _feetController.text = feet.toString();
    _inchesController.text = inches.toString();
  }

  void _updateHeightDisplay() async {
    // No-op: Controllers are already updated when saving or loading.
    // But if we just switched units, we might want to ensure consistency?
    // Actually, we should update the *other* unit's controllers based on the current one?
    // Or just rely on the DB value?
    // Let's rely on DB value to be safe and consistent.
    final db = DatabaseHelper.instance;
    final heightCm = await db.getUserHeight();
    if (heightCm != null && mounted) {
      setState(() {
        _updateControllersFromCm(heightCm);
      });
    }
  }

  Future<void> _saveName(String value) async {
    await DatabaseHelper.instance.setUserName(value);
  }

  Future<void> _saveDob(DateTime date) async {
    setState(() => _selectedDob = date);
    await DatabaseHelper.instance.setUserDob(date);
  }

  Future<void> _saveSex(String value) async {
    setState(() => _selectedSex = value);
    await DatabaseHelper.instance.setUserSex(value);
  }

  Future<void> _saveHeightCm(String value) async {
    if (value.isEmpty) return;
    final cm = double.tryParse(value);
    if (cm != null) {
      await DatabaseHelper.instance.setUserHeight(cm);
      // Update imperial controllers silently?
      // Or wait for next load? Let's just update DB.
    }
  }

  Future<void> _saveHeightImperial() async {
    final feetText = _feetController.text;
    final inchesText = _inchesController.text;

    if (feetText.isEmpty && inchesText.isEmpty) return;

    final feet = int.tryParse(feetText) ?? 0;
    final inches = int.tryParse(inchesText) ?? 0;

    final cm = (feet * 12 + inches) * 2.54;
    await DatabaseHelper.instance.setUserHeight(cm);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "App Theme",
              style: AppTextStyles.headlineMedium.copyWith(
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            _buildGlassContainer(
              context,
              child: ValueListenableBuilder<ThemeMode>(
                valueListenable: widget.themeNotifier,
                builder: (context, currentMode, child) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _ThemeButton(
                        icon: Icons.brightness_auto_rounded,
                        label: "Auto",
                        isSelected: currentMode == ThemeMode.system,
                        onTap: () =>
                            widget.themeNotifier.value = ThemeMode.system,
                      ),
                      _ThemeButton(
                        icon: Icons.light_mode_rounded,
                        label: "Light",
                        isSelected: currentMode == ThemeMode.light,
                        onTap: () =>
                            widget.themeNotifier.value = ThemeMode.light,
                      ),
                      _ThemeButton(
                        icon: Icons.dark_mode_rounded,
                        label: "Dark",
                        isSelected: currentMode == ThemeMode.dark,
                        onTap: () =>
                            widget.themeNotifier.value = ThemeMode.dark,
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 32),
            Text(
              "Personal Details",
              style: AppTextStyles.headlineMedium.copyWith(
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            _buildGlassContainer(
              context,
              child: Column(
                children: [
                  _buildTextField(
                    label: "Name",
                    controller: _nameController,
                    onChanged: _saveName,
                    icon: Icons.person_rounded,
                  ),
                  const Divider(height: 24),
                  _buildDatePicker(context),
                  const Divider(height: 24),
                  _buildSexSelector(context),
                  const Divider(height: 24),
                  const Divider(height: 24),
                  _buildHeightInput(context),
                  const Divider(height: 24),
                  const Divider(height: 24),
                  Text(
                    "Menstrual Health",
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  // Cycle Length Field with Calculated Info
                  StatefulBuilder(
                    builder: (context, setStateField) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _cycleLengthController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: "Cycle Length (Days)",
                              prefixIcon: const Icon(
                                Icons.loop_rounded,
                                size: 20,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              suffixIcon:
                                  _cycleLengthController.text.isNotEmpty &&
                                      _calculatedCycleInfo != null &&
                                      _cycleLengthController.text !=
                                          _calculatedCycleInfo!['average']
                                              .toString()
                                  ? IconButton(
                                      icon: const Icon(Icons.restore, size: 20),
                                      tooltip: "Reset to Calculated",
                                      onPressed: () async {
                                        // Reset to null in DB (auto/calculated)
                                        // But CycleRepository setCycleLength takes int.
                                        // We might need a way to clear it.
                                        // Checking CycleRepository... setCycleLength calls DB insert/replace.
                                        // We need a delete logic or set to -1?
                                        // For now, let's just allow setting it to the calculated value manually.
                                        // Or better, let's update repository to allow clearing?
                                        // The user requirement says "Settings should reflect the cycle length... user should be able to update it".
                                        // If I set it to the calculated value, it's effectively the same.

                                        if (_calculatedCycleInfo != null) {
                                          final avg =
                                              _calculatedCycleInfo!['average'];
                                          _cycleLengthController.text = avg
                                              .toString();
                                          await _cycleRepo.setCycleLength(
                                            avg,
                                          ); // Use explicit value
                                          // Ideally we would "clear" the override, but setting to average is fine.
                                          setStateField(() {});
                                        }
                                      },
                                    )
                                  : null,
                            ),
                            onChanged: (val) async {
                              setStateField(() {}); // Update suffix icon
                              if (val.isNotEmpty) {
                                final days = int.tryParse(val);
                                if (days != null) {
                                  await _cycleRepo.setCycleLength(days);
                                }
                              }
                            },
                          ),
                          if (_calculatedCycleInfo != null)
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 52,
                                bottom: 8,
                                right: 16,
                              ),
                              child: Text(
                                _cycleLengthController.text ==
                                        _calculatedCycleInfo!['average']
                                            .toString()
                                    ? "Matches calculated average (${_calculatedCycleInfo!['count']} cycles)"
                                    : "Calculated average: ${_calculatedCycleInfo!['average']} days (${_calculatedCycleInfo!['count']} cycles)",
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.color
                                          ?.withOpacity(0.7),
                                    ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const Divider(height: 16),
                  StatefulBuilder(
                    builder: (context, setStateField) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _bleedingLengthController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: "Typical Bleeding Length (Days)",
                              prefixIcon: const Icon(
                                Icons.bloodtype_rounded,
                                size: 20,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              suffixIcon:
                                  _bleedingLengthController.text.isNotEmpty &&
                                      _calculatedBleedingInfo != null &&
                                      _bleedingLengthController.text !=
                                          _calculatedBleedingInfo!['average']
                                              .toString()
                                  ? IconButton(
                                      icon: const Icon(Icons.restore, size: 20),
                                      tooltip: "Reset to Calculated",
                                      onPressed: () async {
                                        if (_calculatedBleedingInfo != null) {
                                          final avg =
                                              _calculatedBleedingInfo!['average'];
                                          _bleedingLengthController.text = avg
                                              .toString();
                                          await _cycleRepo.setBleedingLength(
                                            avg,
                                          );
                                          setStateField(() {});
                                        }
                                      },
                                    )
                                  : null,
                            ),
                            onChanged: (val) async {
                              setStateField(() {});
                              if (val.isNotEmpty) {
                                final days = int.tryParse(val);
                                if (days != null) {
                                  await _cycleRepo.setBleedingLength(days);
                                }
                              }
                            },
                          ),
                          if (_calculatedBleedingInfo != null)
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 52,
                                bottom: 8,
                                right: 16,
                              ),
                              child: Text(
                                _bleedingLengthController.text ==
                                        _calculatedBleedingInfo!['average']
                                            .toString()
                                    ? "Matches calculated average (${_calculatedBleedingInfo!['count']} bleeding cycles)"
                                    : "Calculated average: ${_calculatedBleedingInfo!['average']} days (${_calculatedBleedingInfo!['count']} bleeding cycles)",
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.color
                                          ?.withOpacity(0.7),
                                    ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassContainer(BuildContext context, {required Widget child}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF2C2C3E).withOpacity(0.7)
                : const Color(0xFFE8F4F8).withOpacity(0.8),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.1)
                  : Colors.white.withOpacity(0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required Function(String) onChanged,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }

  Widget _buildDatePicker(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _selectedDob ?? DateTime(2000),
          firstDate: DateTime(1900),
          lastDate: DateTime.now(),
        );
        if (picked != null) {
          _saveDob(picked);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_rounded, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _selectedDob == null
                    ? "Select Birthdate"
                    : DateFormat.yMMMd().format(_selectedDob!),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildSexSelector(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 12, right: 12),
            child: Icon(Icons.wc_rounded, size: 20),
          ),
          Expanded(
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Male', label: Text('Male')),
                ButtonSegment(value: 'Female', label: Text('Female')),
              ],
              selected: {_selectedSex},
              onSelectionChanged: (Set<String> newSelection) {
                _saveSex(newSelection.first);
              },
              style: ButtonStyle(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeightInput(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (_isCm)
          Expanded(
            child: TextField(
              controller: _heightController,
              keyboardType: TextInputType.number,
              onChanged: _saveHeightCm,
              decoration: const InputDecoration(
                labelText: "Height (cm)",
                prefixIcon: Icon(Icons.height_rounded, size: 20),
                border: InputBorder.none,
              ),
            ),
          )
        else ...[
          Expanded(
            child: TextField(
              controller: _feetController,
              keyboardType: TextInputType.number,
              onChanged: (_) => _saveHeightImperial(),
              decoration: const InputDecoration(
                labelText: "Feet",
                prefixIcon: Icon(Icons.height_rounded, size: 20),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              controller: _inchesController,
              keyboardType: TextInputType.number,
              onChanged: (_) => _saveHeightImperial(),
              decoration: const InputDecoration(
                labelText: "Inches",
                border: InputBorder.none,
              ),
            ),
          ),
        ],
        Container(
          height: 32,
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              _UnitToggle(
                label: "cm",
                isSelected: _isCm,
                onTap: () {
                  if (!_isCm) {
                    setState(() => _isCm = true);
                    _updateHeightDisplay();
                  }
                },
              ),
              _UnitToggle(
                label: "ft",
                isSelected: !_isCm,
                onTap: () {
                  if (_isCm) {
                    setState(() => _isCm = false);
                    _updateHeightDisplay();
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UnitToggle extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _UnitToggle({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).primaryColor
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? Colors.white
                : Theme.of(context).textTheme.bodyMedium?.color,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _ThemeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.symptomAnalysis : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : AppColors.textSecondary,
              size: 20,
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
