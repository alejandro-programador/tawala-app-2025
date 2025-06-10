import 'package:flutter/material.dart';

class ExampleProvider with ChangeNotifier {
  String _data = 'Initial data';

  String get data => _data;

  void updateData(String newData) {
    _data = newData;
    notifyListeners();
  }
} 