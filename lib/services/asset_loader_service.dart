import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/app_config.dart';

class ConfigService {
  Future<AppConfig> loadDefaults() async {
    final jsonString = await rootBundle.loadString(
      'assets/config/defaults.json',
    );

    return AppConfig.fromJson(jsonDecode(jsonString));
  }
}
