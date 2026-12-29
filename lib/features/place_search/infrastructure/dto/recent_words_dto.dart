import '../../domain/value_object/recent_words.dart';

/// 기기에 남기는 최근에 찾은 말. 약속과 다르면 [FormatException]을 던진다.
class RecentWordsDto {
  const RecentWordsDto(this.words);

  RecentWordsDto.of(RecentWords recent) : words = recent.words;

  factory RecentWordsDto.fromJson(Map<String, dynamic> json) =>
      switch (json['words']) {
        final List<dynamic> words when words.every((word) => word is String) =>
          RecentWordsDto(words.cast()),
        _ => throw const FormatException('최근에 찾은 말의 모양이 다르다'),
      };

  final List<String> words;

  Map<String, dynamic> toJson() => {'words': words};

  RecentWords toRecentWords() => RecentWords(words);
}
