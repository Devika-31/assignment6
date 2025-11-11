import 'dart:convert';
import 'dart:io';

import 'package:assignment6/presentation/Joke.dart';
import 'package:assignment6/utils/enums/Model.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'model/Quote.dart';

void main() {
  runApp(const QuoteJokeApp());
}

class QuoteJokeApp extends StatelessWidget {
  const QuoteJokeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quote & Joke Generator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.indigo,
      ),
      home: const HomePage(),
    );
  }
}


class ApiService {
  // Quotable random quote
  static Future<Quote> fetchRandomQuote() async {
    final uri = Uri.parse('https://api.quotable.io/random');
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      final map = json.decode(res.body) as Map<String, dynamic>;
      return Quote.fromJson(map);
    } else {
      throw HttpException('Failed to fetch quote: ${res.statusCode}');
    }
  }

  // JokeAPI random joke - exclude nsfw, religious, political etc for safe content
  static Future<Joke> fetchRandomJoke() async {
    final uri = Uri.parse('https://v2.jokeapi.dev/joke/Any?blacklistFlags=nsfw,racist,sexist,explicit&type=single,twopart');
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      final map = json.decode(res.body) as Map<String, dynamic>;
      if (map['error'] == true) {
        throw HttpException('Joke API error');
      }
      return Joke.fromJson(map);
    } else {
      throw HttpException('Failed to fetch joke: ${res.statusCode}');
    }
  }
}

/* ----------------------------
   UI
   ---------------------------- */



class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Mode _mode = Mode.quote;

  // State fields (either _quote or _joke will be populated)
  Quote? _quote;
  Joke? _joke;

  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchCurrent(); // fetch initial (quote by default)
  }

  Future<void> _fetchCurrent() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_mode == Mode.quote) {
        final q = await ApiService.fetchRandomQuote();
        setState(() {
          _quote = q;
          _joke = null;
        });
      } else {
        final j = await ApiService.fetchRandomJoke();
        setState(() {
          _joke = j;
          _quote = null;
        });
      }
    } on SocketException {
      setState(() {
        _error = 'No internet connection. Please check your network.';
      });
    } on HttpException catch (e) {
      setState(() {
        _error = e.message;
      });
    } on FormatException {
      setState(() {
        _error = 'Unexpected response format from server.';
      });
    } catch (e) {
      setState(() {
        _error = 'An unexpected error occurred: $e';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  // Switch mode and fetch new item in that mode
  Future<void> _switchMode(Mode m) async {
    if (m == _mode) return;
    setState(() {
      _mode = m;
      _quote = null;
      _joke = null;
      _error = null;
    });
    await _fetchCurrent();
  }

  Widget _buildContent() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 12),
              ElevatedButton.icon(onPressed: _fetchCurrent, icon: const Icon(Icons.refresh), label: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    // Show quote
    if (_mode == Mode.quote && _quote != null) {
      return _quoteCard(_quote!);
    }

    // Show joke
    if (_mode == Mode.joke && _joke != null) {
      return _jokeCard(_joke!);
    }

    // Empty state (shouldn't happen often)
    return Center(
      child: Text('Tap "New" to fetch a ${_mode == Mode.quote ? 'quote' : 'joke'}'),
    );
  }

  Widget _quoteCard(Quote q) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.format_quote, size: 40, color: Colors.indigo),
            const SizedBox(height: 12),
            Text(
              q.content,
              style: const TextStyle(fontSize: 20, fontStyle: FontStyle.italic),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: Text('- ${q.author}', style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _jokeCard(Joke j) {
    // Show two-part with small spacing and a playful emoji
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(j.category.toUpperCase(), style: const TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 8),
            if (j.type == 'single') ...[
              const Icon(Icons.mood, size: 36, color: Colors.orange),
              const SizedBox(height: 10),
              Text(j.joke ?? '', style: const TextStyle(fontSize: 18), textAlign: TextAlign.center),
            ] else ...[
              const Icon(Icons.emoji_people, size: 36, color: Colors.orange),
              const SizedBox(height: 10),
              Text(j.setup ?? '', style: const TextStyle(fontSize: 18), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              // delivery after a short pause could be animated; keep simple:
              Text(j.delivery ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }

  // Build top toggle buttons and action row
  @override
  Widget build(BuildContext context) {
    final isQuote = _mode == Mode.quote;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quote & Joke Generator'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _fetchCurrent,
            icon: const Icon(Icons.refresh),
            tooltip: 'Fetch new',
          )
        ],
      ),
      body: Column(
        children: [
          // Mode toggle row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _switchMode(Mode.quote),
                    icon: const Icon(Icons.menu_book),
                    label: const Text('Quote'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isQuote ? Colors.indigo : Colors.grey[200],
                      foregroundColor: isQuote ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _switchMode(Mode.joke),
                    icon: const Icon(Icons.emoji_emotions),
                    label: const Text('Joke'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: !isQuote ? Colors.indigo : Colors.grey[200],
                      foregroundColor: !isQuote ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Content area (expanded)
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchCurrent,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.68,
                  child: Center(child: _buildContent()),
                ),
              ),
            ),
          ),

          // Footer: quick controls
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _fetchCurrent,
                    icon: const Icon(Icons.refresh),
                    label: const Text('New'),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: () {
                    // Optional: copy to clipboard or share - kept simple with a dialog fallback
                    final content = _mode == Mode.quote
                        ? (_quote != null ? '"${_quote!.content}" — ${_quote!.author}' : 'Nothing to share')
                        : (_joke != null
                        ? (_joke!.type == 'single' ? _joke!.joke! : '${_joke!.setup}\n\n${_joke!.delivery}')
                        : 'Nothing to share');
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Share (copy)'),
                        content: SelectableText(content),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.share),
                  label: const Text('Share'),
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}
