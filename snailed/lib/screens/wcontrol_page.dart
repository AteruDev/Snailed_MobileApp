import 'package:flutter/material.dart';

class WaveControlPage extends StatefulWidget {
  const WaveControlPage({super.key});

  @override
  State<WaveControlPage> createState() => _WaveControlPageState();
}

class _WaveControlPageState extends State<WaveControlPage> {
  bool _manualMode = true;
  int _selectedTimer = 12;
  bool _waveRunning = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Text("Wave Control",
            style: TextStyle(
                color: Colors.black, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Mode Selection ---
            const Text("Control Mode",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                _modeButton("Manual", _manualMode, () {
                  setState(() => _manualMode = true);
                }),
                const SizedBox(width: 12),
                _modeButton("Timer", !_manualMode, () {
                  setState(() => _manualMode = false);
                }),
              ],
            ),
            const SizedBox(height: 20),

            
            if (!_manualMode) ...[
              const Text("Select Duration",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [12, 10, 8].map((time) {
                  return ChoiceChip(
                    label: Text("$time mins"),
                    selected: _selectedTimer == time,
                    selectedColor: Colors.green,
                    onSelected: (_) {
                      setState(() => _selectedTimer = time);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],

            
            Expanded(
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  height: 160,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _waveRunning
                          ? [Colors.green, Colors.lightGreenAccent]
                          : [Colors.grey[300]!, Colors.grey[200]!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 6,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      _waveRunning
                          ? "Wave System is Running"
                          : "Wave System is Idle",
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _waveRunning ? Colors.white : Colors.black54),
                    ),
                  ),
                ),
              ),
            ),

            
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _waveRunning ? Colors.red : Colors.green,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                setState(() => _waveRunning = !_waveRunning);
              },
              child: Text(
                _waveRunning ? "Stop Wave" : "Start Wave",
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeButton(String text, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active ? Colors.green : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green),
          ),
          child: Center(
            child: Text(text,
                style: TextStyle(
                    color: active ? Colors.white : Colors.green,
                    fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }
}
