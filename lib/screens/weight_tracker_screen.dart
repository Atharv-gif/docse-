import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/database_helper.dart';
import '../widgets/animated_gradient_background.dart';
import '../theme/colors.dart';
import 'weight_history_screen.dart';

class WeightTrackerScreen extends StatefulWidget {
  const WeightTrackerScreen({super.key});

  @override
  State<WeightTrackerScreen> createState() => _WeightTrackerScreenState();
}

enum ChartPeriod { weekly, monthly, yearly }

class _WeightTrackerScreenState extends State<WeightTrackerScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Map<String, dynamic>> _weightHistory = [];
  double? _targetWeight;
  double? _currentWeight;
  double? _userHeight; // in cm
  ChartPeriod _chartPeriod = ChartPeriod.weekly;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final weights = await _dbHelper.getWeights();
    final target = await _dbHelper.getTargetWeight();
    final height = await _dbHelper.getUserHeight();

    setState(() {
      _weightHistory = weights;
      if (weights.isNotEmpty) {
        _currentWeight = weights.last['weight'] as double;
      }
      _targetWeight = target;
      _userHeight = height;
    });
  }

  Future<void> _addWeight() async {
    final TextEditingController controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Weight'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Weight (kg)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final weight = double.tryParse(controller.text);
              if (weight != null) {
                await _dbHelper.addWeight(weight, DateTime.now());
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

  Future<void> _setTargetWeight() async {
    final TextEditingController controller = TextEditingController(
      text: _targetWeight?.toString() ?? '',
    );
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Target Weight'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Target Weight (kg)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final weight = double.tryParse(controller.text);
              if (weight != null) {
                await _dbHelper.setTargetWeight(weight);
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
              'https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?q=80&w=3270&auto=format&fit=crop',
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
                                    "Weight Tracker",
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
                                    onPressed: _addWeight,
                                    icon: const Icon(
                                      Icons.add_circle_outline,
                                      size: 32,
                                    ),
                                    color: isDark
                                        ? AppColors.weight
                                        : const Color(0xFF2D9F5D),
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
                                      "Current",
                                      _currentWeight?.toStringAsFixed(1) ??
                                          "--",
                                      "kg",
                                      Icons.monitor_weight_outlined,
                                      _addWeight,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _buildStatCard(
                                      context,
                                      "Target",
                                      _targetWeight?.toStringAsFixed(1) ?? "--",
                                      "kg",
                                      Icons.flag_outlined,
                                      _setTargetWeight,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 32),

                              // BMI & Insights Section
                              if (_userHeight == null)
                                _buildMissingHeightAlert(context, isDark)
                              else ...[
                                _buildHealthyWeightSection(context, isDark),
                                const SizedBox(height: 24),
                                if (_currentWeight != null)
                                  _buildBMISection(context, isDark)
                                else
                                  _buildAddWeightPrompt(context, isDark),
                              ],

                              const SizedBox(height: 32),

                              // Graph Header & Filter
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Progress",
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  SegmentedButton<ChartPeriod>(
                                    segments: const [
                                      ButtonSegment(
                                        value: ChartPeriod.weekly,
                                        label: Text('1W'),
                                      ),
                                      ButtonSegment(
                                        value: ChartPeriod.monthly,
                                        label: Text('1M'),
                                      ),
                                      ButtonSegment(
                                        value: ChartPeriod.yearly,
                                        label: Text('1Y'),
                                      ),
                                    ],
                                    selected: {_chartPeriod},
                                    onSelectionChanged:
                                        (Set<ChartPeriod> newSelection) {
                                          setState(() {
                                            _chartPeriod = newSelection.first;
                                          });
                                        },
                                    style: ButtonStyle(
                                      visualDensity: VisualDensity.compact,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      backgroundColor:
                                          MaterialStateProperty.resolveWith((
                                            states,
                                          ) {
                                            if (states.contains(
                                              MaterialState.selected,
                                            )) {
                                              final color = isDark
                                                  ? AppColors.weight
                                                  : const Color(0xFF2D9F5D);
                                              return color.withOpacity(0.2);
                                            }
                                            return Colors.transparent;
                                          }),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Container(
                                height: 300,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.2),
                                  ),
                                ),
                                child: _weightHistory.isEmpty
                                    ? const Center(
                                        child: Text("No data available"),
                                      )
                                    : LineChart(_buildChartData(isDark)),
                              ),
                              const SizedBox(height: 16),
                              Center(
                                child: TextButton.icon(
                                  onPressed: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const WeightHistoryScreen(),
                                      ),
                                    );
                                    _loadData();
                                  },
                                  icon: const Icon(Icons.history),
                                  label: const Text("View History"),
                                  style: TextButton.styleFrom(
                                    foregroundColor: isDark
                                        ? AppColors.weight
                                        : const Color(0xFF2D9F5D),
                                  ),
                                ),
                              ),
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

          // Back Button (Moved to end for Z-index)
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
                Icon(
                  icon,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.weight
                      : const Color(0xFF2D9F5D),
                ),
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

  Widget _buildMissingHeightAlert(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.1)
              : Colors.orange.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: isDark ? Colors.white70 : Colors.orange,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              "Set your height in Settings to unlock BMI insights.",
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBMISection(BuildContext context, bool isDark) {
    final heightM = _userHeight! / 100;
    final bmi = _currentWeight! / (heightM * heightM);
    final (category, color) = _getBMICategory(bmi);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "BMI Calculator",
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withOpacity(0.5)),
                ),
                child: Text(
                  category,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                bmi.toStringAsFixed(1),
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  "kg/m²",
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Simple Gauge
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  Expanded(
                    flex: 85,
                    child: Container(color: Colors.blue.withOpacity(0.3)),
                  ), // Underweight (10.0 - 18.5 = 8.5)
                  Expanded(
                    flex: 65,
                    child: Container(color: Colors.green),
                  ), // Normal (18.5 - 25.0 = 6.5)
                  Expanded(
                    flex: 50,
                    child: Container(color: Colors.orange),
                  ), // Overweight (25.0 - 30.0 = 5.0)
                  Expanded(
                    flex: 100,
                    child: Container(color: Colors.red),
                  ), // Obese (30.0 - 40.0 = 10.0)
                ],
              ),
            ),
          ),
          // Indicator
          LayoutBuilder(
            builder: (context, constraints) {
              // Map BMI 10-40 to width
              final clampedBMI = bmi.clamp(10.0, 40.0);
              final percent = (clampedBMI - 10) / 30;
              return Padding(
                padding: EdgeInsets.only(left: constraints.maxWidth * percent),
                child: Icon(Icons.arrow_drop_up, color: color, size: 24),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHealthyWeightSection(BuildContext context, bool isDark) {
    final heightM = _userHeight! / 100;
    // Healthy Range: BMI 18.5 - 24.9
    final minHealthy = 18.5 * heightM * heightM;
    final maxHealthy = 24.9 * heightM * heightM;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.1)
              : Colors.green.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.health_and_safety_outlined,
            size: 24,
            color: isDark ? Colors.white70 : Colors.green,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Recommended Weight",
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${minHealthy.toStringAsFixed(1)} kg - ${maxHealthy.toStringAsFixed(1)} kg",
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddWeightPrompt(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.1)
              : Colors.blue.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.monitor_weight_outlined,
            color: isDark ? Colors.white70 : Colors.blue,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              "Add a weight measurement to see your BMI.",
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ),
          IconButton(
            onPressed: _addWeight,
            icon: Icon(
              Icons.add_circle,
              color: isDark ? Colors.white : Colors.blue,
            ),
          ),
        ],
      ),
    );
  }

  (String, Color) _getBMICategory(double bmi) {
    if (bmi < 18.5) return ("Underweight", Colors.orange);
    if (bmi < 25) return ("Normal", Colors.green);
    if (bmi < 30) return ("Overweight", Colors.orange);
    return ("Obese", Colors.red);
  }

  LineChartData _buildChartData(bool isDark) {
    if (_weightHistory.isEmpty) return LineChartData();

    final now = DateTime.now();
    final cutoff = switch (_chartPeriod) {
      ChartPeriod.weekly => now.subtract(const Duration(days: 7)),
      ChartPeriod.monthly => now.subtract(const Duration(days: 30)),
      ChartPeriod.yearly => now.subtract(const Duration(days: 365)),
    };

    final filteredData = _weightHistory.where((entry) {
      final date = DateTime.parse(entry['date'] as String);
      return date.isAfter(cutoff);
    }).toList();

    if (filteredData.isEmpty) return LineChartData();

    final spots = filteredData.map((e) {
      final date = DateTime.parse(e['date'] as String);
      return FlSpot(
        date.millisecondsSinceEpoch.toDouble(),
        e['weight'] as double,
      );
    }).toList();

    double minWeight = filteredData
        .map((e) => e['weight'] as double)
        .reduce((a, b) => a < b ? a : b);
    double maxWeight = filteredData
        .map((e) => e['weight'] as double)
        .reduce((a, b) => a > b ? a : b);

    // Adjust min/max to include target weight if it exists
    if (_targetWeight != null) {
      minWeight = minWeight < _targetWeight! ? minWeight : _targetWeight!;
      maxWeight = maxWeight > _targetWeight! ? maxWeight : _targetWeight!;
    }

    return LineChartData(
      minY: minWeight - 30,
      maxY: maxWeight + 30,
      gridData: FlGridData(show: false),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(
          sideTitles: SideTitles(showTitles: true, reservedSize: 40),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
              String text;
              switch (_chartPeriod) {
                case ChartPeriod.weekly:
                  text = "${date.day}/${date.month}";
                case ChartPeriod.monthly:
                  text = "${date.day}/${date.month}";
                case ChartPeriod.yearly:
                  text = "${date.month}/${date.year}";
              }
              return Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(text, style: const TextStyle(fontSize: 10)),
              );
            },
          ),
        ),
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      extraLinesData: _targetWeight != null
          ? ExtraLinesData(
              horizontalLines: [
                HorizontalLine(
                  y: _targetWeight!,
                  color: Colors.red,
                  strokeWidth: 2,
                  dashArray: [5, 5],
                ),
              ],
            )
          : null,
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: isDark ? AppColors.weight : const Color(0xFF2D9F5D),
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(show: true),
          belowBarData: BarAreaData(
            show: true,
            color: (isDark ? AppColors.weight : const Color(0xFF2D9F5D))
                .withOpacity(0.2),
          ),
        ),
      ],
    );
  }
}
