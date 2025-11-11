import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class Joke {
  // JokeAPI returns either 'single' (joke) or 'twopart' (setup + delivery)
  final String type; // 'single' or 'twopart'
  final String? joke;
  final String? setup;
  final String? delivery;
  final String category;

  Joke({
    required this.type,
    this.joke,
    this.setup,
    this.delivery,
    required this.category,
  });

  factory Joke.fromJson(Map<String, dynamic> json) {
    return Joke(
      type: json['type'] ?? 'single',
      joke: json['joke'],
      setup: json['setup'],
      delivery: json['delivery'],
      category: json['category'] ?? 'Misc',
    );
  }
}
