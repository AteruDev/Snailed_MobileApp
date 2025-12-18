import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<int?> snailActivity = [];
  List<int?> waterLevel = [];
  List<int?> temperature = [];
  bool isLoading = true;
  int currentWeekOffset = 0;
  String weekRange = "";
  int maxWeeks = 0;

  @override
  void initState() {
    super.initState();
    fetchHistory();
  }

  Future<void> fetchHistory() async {
    try {
      final response = await http.get(
        Uri.parse(
          "https://aliceblue-cormorant-199168.hostingersite.com/snailed_backend.php?action=getSensorHistory&week=$currentWeekOffset",
        ),
      );

      if (response.statusCode == 200) {
        final body = json.decode(response.body);

        if (body['success'] == true) {
          final List<dynamic> records = body['data'];

          List<int?> tempData = List.filled(7, null);
          List<int?> waterData = List.filled(7, null);

          for (var row in records) {
            DateTime createdAt = DateTime.parse(row['date']);
            int weekdayIndex = createdAt.weekday - 1;

            int? tempVal = (row['water_temperature'] != null)
                ? double.tryParse(row['water_temperature'].toString())?.round()
                : null;

            int? waterVal = (row['water_level'] != null)
                ? double.tryParse(row['water_level'].toString())?.round()
                : null;

            if (tempVal != null) tempData[weekdayIndex] = tempVal;
            if (waterVal != null) waterData[weekdayIndex] = waterVal;
          }

          String range = body['week_range'] ?? "";

          if (body['earliest_date'] != null) {
            DateTime earliest = DateTime.parse(body['earliest_date']);
            maxWeeks = DateTime.now().difference(earliest).inDays ~/ 7;
          }

          setState(() {
            waterLevel = waterData;
            temperature = tempData;
            snailActivity = [5, 4, 6, 7, 3, 2, 4]; // placeholder
            weekRange = range;
            isLoading = false;
          });
        } else {
          throw Exception(body['error'] ?? "API error");
        }
      } else {
        throw Exception("Failed to load history");
      }
    } catch (e) {
      print("Error fetching history: $e");
      setState(() => isLoading = false);
    }
  }

  void changeWeek(int offset) {
    setState(() {
      currentWeekOffset = offset;
      isLoading = true;
    });
    fetchHistory();
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
appBar: AppBar(
  backgroundColor: Colors.green, // Always green
  title: Text(
    "History ($weekRange)",   // ← UPDATED
    style: TextStyle(
      color: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black,
    ),
  ),
  iconTheme: IconThemeData(
    color: Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : Colors.black,
  ),
  actions: [
    PopupMenuButton<int>(
      icon: Icon(
        Icons.more_vert,
        color: Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.black,
      ),
      onSelected: (value) => changeWeek(value),
      itemBuilder: (context) {
        return List.generate(maxWeeks + 1, (i) {
          if (i == 0) return const PopupMenuItem(value: 0, child: Text("This Week"));
          if (i == 1) return const PopupMenuItem(value: 1, child: Text("Last Week"));
          return PopupMenuItem(value: i, child: Text("$i Weeks Ago"));
        });
      },
    ),
  ],
),

      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Activity History",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context)
                                .textTheme
                                .bodyLarge!
                                .color,
                          ),
                        ),
                        Text(
                          "Weekly Overview\n$weekRange",
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .textTheme
                                .bodySmall!
                                .color!
                                .withOpacity(.7),
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    _chartCard(context, "Water Level", Colors.blue, waterLevel),
                    _chartCard(
                        context, "Temperature Level", Colors.orange, temperature),
                  ],
                ),
              ),
      ),
    );
  }

  // ---- FIXED CHART CARD FOR DARK MODE ----
  static Widget _chartCard(
      BuildContext context, String title, Color color, List<int?> values) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : Colors.grey.withOpacity(0.2),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).textTheme.bodyLarge!.color,
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            height: 180,
            child: values.isEmpty
                ? Center(
                    child: Text(
                      "No data",
                      style: TextStyle(
                        color: Theme.of(context)
                            .textTheme
                            .bodyMedium!
                            .color,
                      ),
                    ),
                  )
                : BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            getTitlesWidget: (value, meta) => Text(
                              value.toInt().toString(),
                              style: TextStyle(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall!
                                    .color,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                              return Text(
                                days[value.toInt() % days.length],
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodySmall!
                                      .color,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 5,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: Theme.of(context)
                              .dividerColor
                              .withOpacity(0.4),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: values.asMap().entries.map((entry) {
                        int index = entry.key;
                        int? val = entry.value;
                        return BarChartGroupData(
                          x: index,
                          barRods: [
                            if (val != null)
                              BarChartRodData(
                                toY: val.toDouble(),
                                color: color,
                                width: 14,
                                borderRadius: BorderRadius.circular(4),
                              ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
