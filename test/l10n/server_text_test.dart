import 'package:filmbuster/core/utils/server_address_validator.dart';
import 'package:filmbuster/domain/models/server_capabilities.dart';
import 'package:filmbuster/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

ServerCapabilities _server({
  List<String> providers = const [],
  bool library = false,
}) => ServerCapabilities(
  version: '1.0.0',
  providers: providers,
  features: ServerFeatures(library: library),
);

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ru = lookupAppLocalizations(const Locale('ru'));

  test('every address problem has its own words in both languages', () {
    for (final texts in [en, ru]) {
      expect(
        ServerAddressProblem.values.map(texts.addressProblem).toSet(),
        hasLength(ServerAddressProblem.values.length),
      );
    }
    expect(
      ru.addressProblem(ServerAddressProblem.empty),
      'Введите адрес сервера.',
    );
  });

  test('lists what a server offers', () {
    final server = _server(
      providers: ['openmovies', 'publicdomain'],
      library: true,
    );

    expect(en.serverFeatures(server), 'Open movies · Public domain · Library');
    expect(
      ru.serverFeatures(server),
      'Открытые фильмы · Общественное достояние · Медиатека',
    );
  });

  test('a server without films of its own offers the catalogue', () {
    expect(en.serverFeatures(_server()), 'TMDB catalogue');
  });
}
