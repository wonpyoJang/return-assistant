import 'package:equatable/equatable.dart';

/// 최근에 찾은 말. 새것이 앞에 오고 같은 말은 한 번만 있다.
class RecentWords extends Equatable {
  const RecentWords([this.words = const []]);

  static const limit = 5;

  final List<String> words;

  RecentWords add(String word) =>
      RecentWords([word, ...remove(word).words].take(limit).toList());

  RecentWords remove(String word) => RecentWords([
    for (final one in words)
      if (one != word) one,
  ]);

  @override
  List<Object?> get props => [words];
}
