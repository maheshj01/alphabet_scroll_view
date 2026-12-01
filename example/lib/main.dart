import 'package:alphabet_scroll_view/alphabet_scroll_view.dart';
import 'package:flutter/material.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Alphabet Scroll View',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: const ContactsPage(),
    );
  }
}

class Contact {
  const Contact(this.name, this.phone);

  final String name;
  final String phone;
}

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  final _controller = AlphabetScrollController();

  late final List<Contact> _contacts = [
    for (final (i, name) in _names.indexed)
      Contact(name, '+1 555 01${(i % 100).toString().padLeft(2, '0')}'),
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  SidebarAlignment _alignment = SidebarAlignment.end;
  bool _showAllLetters = false;
  bool _customOverlay = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        // The controller reports the section at the top of the list.
        title: ValueListenableBuilder<String?>(
          valueListenable: _controller.activeLetter,
          builder: (context, letter, _) => Text('Contacts · ${letter ?? ''}'),
        ),
        actions: [
          IconButton(
            tooltip: 'Jump to M',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => _controller.animateToLetter('M'),
          ),
          PopupMenuButton<String>(
            onSelected: (value) => setState(() {
              switch (value) {
                case 'alignment':
                  _alignment = _alignment == SidebarAlignment.end
                      ? SidebarAlignment.start
                      : SidebarAlignment.end;
                case 'all':
                  _showAllLetters = !_showAllLetters;
                case 'overlay':
                  _customOverlay = !_customOverlay;
              }
            }),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'alignment',
                child: Text('Switch sidebar side'),
              ),
              CheckedPopupMenuItem(
                value: 'all',
                checked: _showAllLetters,
                child: const Text('Show all letters'),
              ),
              CheckedPopupMenuItem(
                value: 'overlay',
                checked: _customOverlay,
                child: const Text('Custom overlay'),
              ),
            ],
          ),
        ],
      ),
      body: AlphabetScrollView.builder(
        controller: _controller,
        itemCount: _contacts.length,
        letterOf: (index) => _contacts[index].name,
        sidebarAlignment: _alignment,
        showAllLetters: _showAllLetters,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        onLetterChanged: (letter) => debugPrint('Scrolled to $letter'),
        sectionHeaderBuilder: (context, letter) => Container(
          color: colors.surfaceContainerHighest,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(letter, style: Theme.of(context).textTheme.titleSmall),
        ),
        overlayBuilder: _customOverlay
            ? (context, letter) => Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.star, size: 72, color: colors.tertiary),
                  Text(
                    letter,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colors.onTertiary,
                    ),
                  ),
                ],
              )
            : null,
        itemBuilder: (context, index) {
          final contact = _contacts[index];
          // Items can have different heights.
          final isFavorite = index % 7 == 0;
          return ListTile(
            leading: CircleAvatar(child: Text(contact.name.characters.first)),
            title: Text(contact.name),
            subtitle: isFavorite
                ? Text('${contact.phone}\nFavorite')
                : Text(contact.phone),
            isThreeLine: isFavorite,
          );
        },
      ),
    );
  }
}

const List<String> _names = [
  'Aaliyah', 'Abel', 'Adaeze', 'Aiko', 'Alejandro', 'Amara', 'Anders', //
  'Bao', 'Beatriz', 'Benedikt', 'Bilal', 'Bongani', 'Bruno',
  'Carmen', 'Chidi', 'Chloé', 'Claudia', 'Cyrus',
  'Dagny', 'Dario', 'Deepa', 'Dmitri',
  'Eamon', 'Elif', 'Émile', 'Esperanza', 'Ezra',
  'Farah', 'Felix', 'Freya',
  'Gabriel', 'Giulia', 'Gunnar',
  'Hana', 'Hassan', 'Hiroshi', 'Hugo',
  'Ibrahim', 'Ines', 'Ingrid', 'Isabela',
  'Jae-won', 'Jamal', 'Javier', 'Johanna',
  'Kai', 'Kamala', 'Keanu', 'Kenji', 'Kofi',
  'Lars', 'Leila', 'Lorenzo', 'Lucía',
  'Malik', 'Mariam', 'Mateo', 'Mei', 'Mirela', 'Moana',
  'Nadia', 'Nikolai', 'Nnamdi', 'Noor',
  'Olu', 'Omar', 'Oona',
  'Paloma', 'Pavel', 'Priya',
  'Quentin', 'Quinn',
  'Rafael', 'Rania', 'Rohan', 'Rosa',
  'Saanvi', 'Santiago', 'Sigrid', 'Soren', 'Sunita',
  'Tadeo', 'Tamar', 'Thandiwe', 'Tomás',
  'Uche', 'Ulla',
  'Valentina', 'Viktor',
  'Wanjiru', 'Wei',
  'Ximena',
  'Yara', 'Yusuf',
  'Zainab', 'Zoltan',
  '007 Agent', '+1 Hotline',
];
