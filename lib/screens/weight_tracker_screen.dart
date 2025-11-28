import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/database_helper.dart';
import '../widgets/animated_gradient_background.dart';
import '../theme/colors.dart';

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
  ChartPeriod _chartPeriod = ChartPeriod.weekly;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final weights = await _dbHelper.getWeights();
    final target = await _dbHelper.getTargetWeight();

    setState(() {
      _weightHistory = weights;
      if (weights.isNotEmpty) {
        _currentWeight = weights.last['weight'] as double;
      }
      _targetWeight = target;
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
                                      null,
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
