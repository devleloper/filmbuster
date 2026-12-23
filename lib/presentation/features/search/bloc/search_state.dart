part of 'search_cubit.dart';

sealed class SearchState extends Equatable {
  const SearchState();

  @override
  List<Object?> get props => const [];
}

class SearchInitial extends SearchState {
  const SearchInitial({this.suggestions = const [], this.history = const []});

  /// Films to pick from without typing.
  final List<TmdbMovie> suggestions;

  /// Recent queries entered by the viewer on this device.
  final List<String> history;

  @override
  List<Object?> get props => [suggestions, history];
}

class SearchLoading extends SearchState {
  const SearchLoading();
}

class SearchSuccess extends SearchState {
  const SearchSuccess(this.results, {required this.query, this.correctedQuery});

  final List<TmdbMovie> results;
  final String query;

  /// Non-null when the original query yielded no matches and a layout-swapped
  /// or transliterated fallback succeeded.
  final String? correctedQuery;

  @override
  List<Object?> get props => [results, query, correctedQuery];
}

class SearchFailure extends SearchState {
  const SearchFailure(this.failure, {required this.query});

  final AppFailure failure;
  final String query;

  String get message => failure.message;

  @override
  List<Object?> get props => [failure, query];
}
