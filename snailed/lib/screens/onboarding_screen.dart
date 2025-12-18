import 'package:flutter/material.dart';
import 'package:flutter_custom_clippers/flutter_custom_clippers.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'login_page.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  _OnboardingScreenState createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;

final List<Map<String, String>> _pages = [
  {
    "title": "Welcome to SNAILED",
    "subtitle": "Your smart farming partner in rice field protection",
    "icon": "🐌",
    "bg": "assets/bg1.jpg"
  },
  {
    "title": "Smart Monitoring",
    "subtitle": "Track water levels, snails, and more using smart sensors.",
    "icon": "📊",
    "bg": "assets/bg2.jpg"
  },
  {
    "title": "Stay Ahead",
    "subtitle": "Get alerts and tips to protect your rice fields efficiently.",
    "icon": "🌾",
    "bg": "assets/bg1.jpg"
  },
];


  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _controller.nextPage(
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LoginPage()),
      );
    }
  }
@override
Widget build(BuildContext context) {
  return Scaffold(
    body: Stack(
      children: [
        
        PageView.builder(
          controller: _controller,
          itemCount: _pages.length,
          onPageChanged: (index) {
            setState(() {
              _currentPage = index;
            });
          },
          itemBuilder: (context, index) {
            return Column(
              children: [
                
                Expanded(
                  flex: 1,
                  child: ClipPath(
                    clipper: WaveClipperTwo(flip: true),
                    child: SizedBox(
                      width: double.infinity,
                      child: Image.asset(
                        _pages[index]["bg"]!,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),

                
                Expanded(
                  flex: 1,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 30, vertical: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _pages[index]["title"]!,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.green[900],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          _pages[index]["subtitle"]!,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.green[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),

        
        Positioned(
          bottom: 30,
          left: 0,
          right: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              
              SmoothPageIndicator(
                controller: _controller,
                count: _pages.length,
                effect: ExpandingDotsEffect(
                  dotColor: Colors.grey.shade300,
                  activeDotColor: Colors.green[700]!,
                  dotHeight: 8,
                  dotWidth: 8,
                  spacing: 6,
                ),
              ),
              SizedBox(height: 20),

              
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 30),
                  child: ElevatedButton(
                    onPressed: _nextPage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[700],
                      padding: EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Text(
                      _currentPage == _pages.length - 1 ? "Get Started" : "Next",
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}


}
