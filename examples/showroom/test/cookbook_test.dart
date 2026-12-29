import 'package:featherline_check/featherline_check.dart';
import 'package:showroom_example/cookbook.dart';

// The manual's cookbook recipes, each checked by itself in every state,
// width, text size and theme.
void main() =>
    checkComponents(recipes, reportPath: 'build/featherline_cookbook.json');
