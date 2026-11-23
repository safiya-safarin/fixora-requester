import 'dart:async';
import 'package:flutter/material.dart';
import '../utils/greeting_helper.dart';

class DynamicGreetingWidget extends StatefulWidget {
  final TextStyle? style;

  const DynamicGreetingWidget({
    super.key,
    this.style,
  });

  @override
  State<DynamicGreetingWidget> createState() => _DynamicGreetingWidgetState();
}

class _DynamicGreetingWidgetState extends State<DynamicGreetingWidget> {
  late String _greeting;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _greeting = GreetingHelper.getGreeting();
    
    // Check every minute to see if the time boundary has crossed
    // This allows the greeting to update without an app restart
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      final newGreeting = GreetingHelper.getGreeting();
      if (newGreeting != _greeting) {
        setState(() {
          _greeting = newGreeting;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _greeting,
      style: widget.style,
    );
  }
}
