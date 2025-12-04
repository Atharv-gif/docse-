import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/database_helper.dart';
import '../services/hydration_repository.dart';
import '../widgets/animated_gradient_background.dart';
import '../theme/colors.dart';

class HydrationTrackerScreen extends StatefulWidget {
  const HydrationTrackerScreen({super.key});

  @override
  State<HydrationTrackerScreen> createState() => _HydrationTrackerScreenState();
}

class _HydrationTrackerScreenState extends State<HydrationTrackerScreen> {
  final HydrationRepository _repository = HydrationRepository();
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  int _currentIntake = 0;
  int _dailyGoal = 2000;
  int _recommendedGoal = 0;
  Map<DateTime, int> _weeklyHistory = {};
  List<Map<String, dynamic>> _customContainers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    // Load hydration data
    final today = DateTime.now();
    final intake = await _repository.getIntake(today);
    final goal = await _repository.getGoal();
    final history = await _repository.getWeeklyIntake();
    final containers = await _repository.getCustomContainers();

    // Load weight for recommendation
    final weights = await _dbHelper.getWeights();
    double? weight;
    if (weights.isNotEmpty) {
      weight = weights.last['weight'] as double;
    }

    // Calculate recommendation: 35ml per kg
    int recommended = 0;
    if (weight != null) {
      recommended = (weight * 35).round();
    }

    if (mounted) {
      setState(() {
        _currentIntake = intake;
        _dailyGoal = goal;
        _recommendedGoal = recommended;
        _weeklyHistory = history;
        _customContainers = containers;
        _isLoading = false;
      });
    }
  }

  Future<void> _addWater() async {
    final TextEditingController controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Water'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Amount (ml)',
            hintText: 'e.g. 250',
            border: OutlineInputBorder(),
            suffixText: 'ml',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final amount = int.tryParse(controller.text);
              if (amount != null && amount > 0) {
                await _repository.addIntake(amount, DateTime.now());
                if (mounted) {
                  Navigator.pop(context);
                  _loadData();
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _setGoal() async {
    final TextEditingController controller = TextEditingController(
      text: _dailyGoal.toString(),
    );
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Daily Goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Goal (ml)',
                border: OutlineInputBorder(),
                suffixText: 'ml',
              ),
            ),
            if (_recommendedGoal > 0) ...[
              const SizedBox(height: 16),
              Text(
                'Recommended based on weight: $_recommendedGoal ml',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey),
              ),
              TextButton(
                onPressed: () {
                  controller.text = _recommendedGoal.toString();
                },
                child: const Text('Use Recommended'),
              ),
            ] else ...[
              const SizedBox(height: 16),
              Text(
                'Tip: Track your weight to get a personalized recommendation.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final goal = int.tryParse(controller.text);
              if (goal != null && goal > 0) {
                await _repository.setGoal(goal);
                if (mounted) {
                  Navigator.pop(context);
                  _loadData();
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _quickAdd(int amount) async {
    await _repository.addIntake(amount, DateTime.now());
    if (mounted) {
      _loadData();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added $amount ml'),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _addCustomContainer() async {
    final nameController = TextEditingController();
    final amountController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Custom Container'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                hintText: 'e.g. My Bottle',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount (ml)',
                hintText: 'e.g. 750',
                border: OutlineInputBorder(),
                suffixText: 'ml',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final amount = int.tryParse(amountController.text);
              if (name.isNotEmpty && amount != null && amount > 0) {
                await _repository.addCustomContainer(name, amount);
                if (mounted) {
                  Navigator.pop(context);
                  _loadData();
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark
        ? AppColors.hydration
        : AppColors.hydrationLight;

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: Stack(
        children: [
          // Hero Image
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 350,
            child: Image.network(
              'https://images.unsplash.com/photo-1548839140-29a749e1cf4d?q=80&w=3000&auto=format&fit=crop',
              fit: BoxFit.cover,
            ),
          ),

          // Content
          Positioned.fill(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: 280)),
                SliverToBoxAdapter(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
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
                                  Text(
                                    "Hydration",
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          fontFamily:
                                              GoogleFonts.poppins().fontFamily,
                                        ),
                                  ),
                                  IconButton(
                                    onPressed: _addWater,
                                    icon: const Icon(
                                      Icons.add_circle_outline,
                                      size: 32,
                                    ),
                                    color: primaryColor,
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
                                      "Today",
                                      "$_currentIntake",
                                      "ml",
                                      Icons.water_drop_outlined,
                                      null,
                                      primaryColor,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _buildStatCard(
                                      context,
                                      "Goal",
                                      "$_dailyGoal",
                                      "ml",
                                      Icons.flag_outlined,
                                      _setGoal,
                                      primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),

                              // Recommendation Hint
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: primaryColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: primaryColor.withOpacity(0.2),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.lightbulb_outline,
                                      color: primaryColor,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        _recommendedGoal > 0
                                            ? "Recommended based on your weight: $_recommendedGoal ml"
                                            : "Tip: Add your weight in Weight Tracker for a personalized goal.",
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: isDark
                                                  ? Colors.white70
                                                  : Colors.black87,
                                              fontSize: 13,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 32),

                              // Quick Add Section
                              _buildQuickAddSection(context, primaryColor),
                              const SizedBox(height: 32),

                              // Progress Indicator
                              Text(
                                "Daily Progress",
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 16),
                              _buildProgressIndicator(context, primaryColor),

                              const SizedBox(height: 32),

                              // 7-Day History
                              Text(
                                "Last 7 Days",
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 16),
                              _buildWeeklyChart(context, primaryColor),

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
    VoidCallback? onTap,
    Color color,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color),
                if (onTap != null)
                  Icon(
                    Icons.edit,
                    size: 16,
                    color: Colors.grey.withOpacity(0.5),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(
              "$label ($unit)",
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator(BuildContext context, Color color) {
    final double progress = (_currentIntake / _dailyGoal).clamp(0.0, 1.0);
    final int remaining = (_dailyGoal - _currentIntake).clamp(0, _dailyGoal);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 20,
              backgroundColor: Colors.grey.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "${(progress * 100).toInt()}%",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                remaining > 0 ? "$remaining ml to go" : "Goal Reached!",
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(BuildContext context, Color primaryColor) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Create list of last 7 days (reversed to show Mon-Sun or just last 7 days)
    // Let's show last 7 days from left to right, ending with today
    final days = List.generate(7, (index) {
      return today.subtract(Duration(days: 6 - index));
    });

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: days.map((date) {
          final intake = _weeklyHistory[date] ?? 0;
          final isGoalMet = intake >= _dailyGoal;
          final isToday = date == today;

          // Calculate height factor (max 1.0)
          // Use a fixed max for scaling, e.g., goal * 1.5 or max intake in history
          final maxVal = _dailyGoal * 1.2;
          final heightFactor = (intake / maxVal).clamp(0.0, 1.0);

          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Bar
              Flexible(
                child: Container(
                  width: 30,
                  height: 140 * heightFactor, // Max height 140
                  decoration: BoxDecoration(
                    color: isGoalMet
                        ? primaryColor.withOpacity(0.8)
                        : Colors.redAccent.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(8),
                    border: isToday
                        ? Border.all(color: Colors.white, width: 2)
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: (isGoalMet ? primaryColor : Colors.redAccent)
                            .withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Day Label
              Text(
                DateFormat('E').format(date), // Mon, Tue, etc.
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                  color: isToday
                      ? Theme.of(context).textTheme.bodySmall?.color
                      : Colors.grey,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildQuickAddSection(BuildContext context, Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Quick Add",
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 100,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            children: [
              _buildQuickAddButton(
                context,
                "Glass",
                250,
                Icons.local_drink,
                primaryColor,
              ),
              const SizedBox(width: 12),
              _buildQuickAddButton(
                context,
                "Bottle",
                500,
                Icons.water_drop,
                primaryColor,
              ),
              const SizedBox(width: 12),
              ..._customContainers.map((container) {
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: _buildQuickAddButton(
                    context,
                    container['name'],
                    container['amount'],
                    Icons.water,
                    primaryColor,
                    isCustom: true,
                  ),
                );
              }),
              _buildAddCustomButton(context, primaryColor),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAddButton(
    BuildContext context,
    String label,
    int amount,
    IconData icon,
    Color color, {
    bool isCustom = false,
  }) {
    return InkWell(
      onTap: () => _quickAdd(amount),
      onLongPress: isCustom
          ? () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete Container?'),
                  content: Text('Remove "$label" from quick add?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text(
                        'Delete',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await _repository.removeCustomContainer(label);
                _loadData();
              }
            }
          : null,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 100,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              "$amount ml",
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddCustomButton(BuildContext context, Color color) {
    return InkWell(
      onTap: _addCustomContainer,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 100,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: color.withOpacity(0.3),
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              "Custom",
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              "Add New",
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: color.withOpacity(0.8)),
            ),
          ],
        ),
      ),
    );
  }
}
