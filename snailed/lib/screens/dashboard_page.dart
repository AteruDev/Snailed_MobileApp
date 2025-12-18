import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'main_page.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard>
    with SingleTickerProviderStateMixin {
  bool _waveActive = false;
  late AnimationController _pulseController;

  double? _temperature;
  double? _waterLevel;
  bool _loading = true;
  bool _sendingStatus = false;

  static const String _sensorApiUrl =
      "https://aliceblue-cormorant-199168.hostingersite.com/snailed_backend.php?action=getSensorData";

  static const String _motorApiUrl =
      "https://aliceblue-cormorant-199168.hostingersite.com/snailed_backend.php?action=updateMotorStatus";

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _fetchSensorData();
    _fetchMotorStatus();
  }

  Future<void> _fetchMotorStatus() async {
  try {
    final res = await http.get(Uri.parse(
      "https://aliceblue-cormorant-199168.hostingersite.com/snailed_backend.php?action=getMotorCommand&user_id=1"
    ));

    if (res.statusCode != 200) throw Exception("HTTP ${res.statusCode}");

    final body = json.decode(res.body);

    if (body['success'] == true && body['command'] != null) {
      if (!mounted) return;
      setState(() {
        _waveActive = body['command'] == 1;
      });
    }
  } catch (e) {
    print("⚠️ Failed to load motor command: $e");
  }
}

  Future<void> _fetchSensorData() async {
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final res = await http.get(Uri.parse(_sensorApiUrl));

      if (res.statusCode != 200) throw Exception("HTTP ${res.statusCode}");
      final body = json.decode(res.body);
      if (body == null || body['success'] != true) {
        throw Exception(body['message'] ?? "Invalid API response");
      }

      final dynamic data = body['data'];
      Map<String, dynamic>? latest;

      if (data is List && data.isNotEmpty) {
        latest = Map<String, dynamic>.from(data[0]);
      } else if (data is Map) {
        latest = Map<String, dynamic>.from(data);
      }

      if (!mounted) return;

      if (latest == null) {
        setState(() {
          _temperature = null;
          _waterLevel = null;
          _loading = false;
        });
        return;
      }

      List<String> tempKeys = [
        'water_temperature',
        'temperature',
        'temp',
        'waterTemp',
        'water_temp'
      ];
      List<String> wlKeys = [
        'water_level',
        'level',
        'waterLevel',
        'water_level_cm',
        'waterlevel'
      ];

      String? tempStr, wlStr;
      for (var k in tempKeys) {
        if (latest.containsKey(k)) {
          tempStr = latest[k]?.toString();
          break;
        }
      }
      for (var k in wlKeys) {
        if (latest.containsKey(k)) {
          wlStr = latest[k]?.toString();
          break;
        }
      }

      double? parsedTemp, parsedLevel;
      if (tempStr != null) {
        parsedTemp =
            double.tryParse(tempStr.replaceAll(RegExp(r'[^0-9\.\-]'), ''));
      }

      if (wlStr != null) {
        final cleanVal = wlStr.replaceAll(RegExp(r'[^0-9\.\-]'), '');
        if (cleanVal == '1') {
          parsedLevel = 5.0; 
        } else if (cleanVal == '0') {
          parsedLevel = 4.0; 
        } else {
          parsedLevel = double.tryParse(cleanVal);
        }
      }

      setState(() {
        _temperature = parsedTemp;
        _waterLevel = parsedLevel;
        _loading = false;
      });
    } catch (e) {
      print("Error fetching sensor data: $e");
      if (!mounted) return;
      setState(() {
        _temperature = null;
        _waterLevel = null;
        _loading = false;
      });
    }
  }

  Future<void> _updateMotorStatus(bool newStatus) async {
    if (_sendingStatus) return;
    setState(() => _sendingStatus = true);

    try {
      final res = await http.post(
        Uri.parse(_motorApiUrl),
        headers: {"Content-Type": "application/x-www-form-urlencoded"},
        body: {
          "user_id": "1",
          "status": newStatus ? "1" : "0",
        },
      );

      if (res.statusCode != 200) throw Exception("HTTP ${res.statusCode}");
      final body = json.decode(res.body);
      if (body['success'] != true) {
        throw Exception(body['error'] ?? "Motor API failed");
      }

      print("✅ Motor status updated: $newStatus");
    } catch (e) {
      print("⚠️ Failed to update motor status: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to update motor status."),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sendingStatus = false);
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

Map<String, dynamic> getSnailActivity() {
  if (_temperature == null || _waterLevel == null) {
    return {
      "text": "No Data",
      "color": Colors.grey,
    };
  }

  bool tempHigh = _temperature! > 28;
  bool waterHigh = _waterLevel! > 0;   

  if (tempHigh && waterHigh) {
    return {
      "text": "Risk High",
      "color": Colors.red,
    };
  } else if (tempHigh || waterHigh) {
    return {
      "text": "Risk Medium",
      "color": Colors.amber, 
    };
  }

  return {
    "text": "Risk Low",
    "color": Colors.green,
  };




  
}



  @override
  Widget build(BuildContext context) {
    final snail = getSnailActivity();
    final brightness = Theme.of(context).brightness;
    final textColor = brightness == Brightness.dark ? Colors.white : Colors.black;
    final cardColor = brightness == Brightness.dark ? Colors.grey[850] : Colors.white;
    final cardShadow = brightness == Brightness.dark
        ? [BoxShadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 3))]
        : [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3))];

    return Scaffold(
      backgroundColor: brightness == Brightness.dark ? Colors.black : Colors.grey[100],
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _fetchSensorData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Image.asset("assets/logo_green.png", height: 40),
                          const SizedBox(width: 8),
                          Text(
                            "SNAILED",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text("Dashboard",
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: textColor)),
                      const SizedBox(height: 4),
                      Text("Field Status",
                          style:
                              TextStyle(color: textColor.withOpacity(0.6), fontSize: 14)),
                      const SizedBox(height: 16),
                      
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _statusCard(
                            "Snail Activity",
                            snail["text"],      // STRING
                            snail["color"],     // COLOR
                            Icons.bug_report,
                            cardColor!,
                            cardShadow,
                            textColor,
                          ),

                          _statusCard(
                              "Temperature",
                              _temperature != null
                                  ? "${_temperature!.toStringAsFixed(1)}°C"
                                  : "--",
                              Colors.orange,
                              Icons.thermostat,
                              cardColor!,
                              cardShadow,
                              textColor),
                          _statusCard(
                              "Water Level",
                              _waterLevel == null
                                  ? "--"
                                  : (_waterLevel == 4.0
                                      ? "<5 cm"
                                      : "${_waterLevel!.toStringAsFixed(1)} cm"),
                              Colors.blue,
                              Icons.water,
                              cardColor!,
                              cardShadow,
                              textColor),
                        ],
                      ),
                      const SizedBox(height: 20),

                      Text("Today Alerts",
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: textColor)),
                      const SizedBox(height: 10),
                      ..._generateAlerts(),

                      const SizedBox(height: 20),

                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          width: double.infinity,
                          constraints: const BoxConstraints(maxWidth: 350),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: cardShadow,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                children: [
                                  Align(
                                    alignment: Alignment.center,
                                    child: Text(
                                      "Wave Control",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              GestureDetector(
                                onTap: _sendingStatus
                                    ? null
                                    : () async {
                                        final newState = !_waveActive;
                                        setState(() {
                                          _waveActive = newState;
                                        });
                                        await _updateMotorStatus(newState);
                                      },
                                child: AnimatedBuilder(
                                  animation: _pulseController,
                                  builder: (context, child) {
                                    double scale = 1 +
                                        (_waveActive
                                            ? (_pulseController.value * 0.1)
                                            : 0);
                                    return Transform.scale(
                                      scale: scale,
                                      child: child,
                                    );
                                  },
                                  child: Container(
                                    height: 120,
                                    width: 120,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: _waveActive
                                            ? [
                                                Colors.green,
                                                Colors.lightGreenAccent
                                              ]
                                            : [
                                                Colors.blue,
                                                Colors.lightBlueAccent
                                              ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _waveActive
                                              ? Colors.green.withOpacity(0.5)
                                              : Colors.blue.withOpacity(0.4),
                                          blurRadius: 12,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: _sendingStatus
                                        ? const Center(
                                            child: CircularProgressIndicator(
                                                color: Colors.white),
                                          )
                                        : Icon(
                                            _waveActive
                                                ? Icons.waves
                                                : Icons.touch_app,
                                            size: 50,
                                            color: Colors.white,
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _waveActive
                                    ? "Wave Active"
                                    : "Activate Wave",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: _waveActive
                                      ? Colors.green
                                      : textColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _statusCard(String title, String value, Color color, IconData icon,
      Color cardColor, List<BoxShadow> cardShadow, Color textColor) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: cardShadow,
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(title,
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w500, color: textColor)),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  List<Widget> _generateAlerts() {
    List<Widget> alerts = [];

    if (_temperature != null) {
      if (_temperature! > 28) {
        alerts.add(_alertCard(
          "High Temperature",
          "Caution: 28 °C detected high risk of snail outbreak!",
          Colors.red,
          Icons.thermostat,
          onHelp: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => MainPage(
                  startIndex: 3,
                  defaultQuestion:
                      "The water temperature is above 28°C. What should I do to protect my rice crop from snail outbreak?",
                ),
              ),
            );
          },
        ));
      } else if (_temperature! < 20) {
        alerts.add(_alertCard(
          "Low Temperature",
          "Cold stress risk",
          Colors.blue,
          Icons.ac_unit,
          onHelp: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => MainPage(
                  startIndex: 3,
                  defaultQuestion:
                      "The water temperature is below 20°C. How can I prevent damage to my rice plants?",
                ),
              ),
            );
          },
        ));
      } else {
        alerts.add(_alertCard(
            "Temperature Stable", "Ideal for rice growth", Colors.green, Icons.thermostat));
      }
    }

    if (_waterLevel != null) {
      if (_waterLevel == 4.0 || (_waterLevel != null && _waterLevel! < 5)) {
        alerts.add(_alertCard(
          "Water Level Normal",
          "Below 5 cm safe for rice field",
          Colors.blue,
          Icons.water,
        ));
      } else if (_waterLevel == 5.0) {
        alerts.add(_alertCard(
          "High Water Level",
          "5 cm water level may encourage snail activity",
          Colors.orange,
          Icons.water,
          onHelp: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => MainPage(
                  startIndex: 3,
                  defaultQuestion:
                      "The water level is above 5 cm. What should I do for my rice field to keep it safe from golden apple snails?",
                ),
              ),
            );
          },
        ));
      }
    }

    return alerts;
  }

  Widget _alertCard(String title, String subtitle, Color color, IconData icon,
      {VoidCallback? onHelp}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.8), color.withOpacity(0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                Text(subtitle,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          if (onHelp != null)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                textStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              onPressed: onHelp,
              child: const Text("HELP"),
            ),
        ],
      ),
    );
  }
}
