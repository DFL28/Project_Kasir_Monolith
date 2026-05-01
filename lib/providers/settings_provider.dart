import 'package:flutter/material.dart';

class SettingsProvider with ChangeNotifier {
  double _taxRate = 0.11; // Default 11%

  double get taxRate => _taxRate;

  void updateTaxRate(double newRate) {
    if (newRate >= 0 && newRate <= 1.0) {
      _taxRate = newRate;
      notifyListeners();
    }
  }
}
