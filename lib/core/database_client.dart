import 'dart:developer' as developer;

import 'package:sqflite/sqflite.dart';

import 'result.dart';

typedef DatabaseRow = Map<String, Object?>;

/// 휴대폰의 데이터베이스가 읽거나 쓰지 못했다. 까닭은 로그에 있다.
class DatabaseFailure {
  const DatabaseFailure();
}

/// 휴대폰의 SQLite 파일 하나를 읽고 쓴다. 표의 모양은 호출하는 쪽이 안다.
/// 고장 나도 던지지 않고 실패를 돌려준다.
class DatabaseClient {
  DatabaseClient(
    this.name, {
    required this.versions,
    this._factory,
    this.log = _developerLog,
  });

  /// 개발 도구에만 보이고 배포한 앱에서는 아무 일도 하지 않는다.
  static void _developerLog(String line) =>
      developer.log(line, name: 'database');

  /// 휴대폰에 만드는 파일의 이름.
  final String name;

  /// 표의 모양을 바꾸는 SQL. 배포한 뒤에는 고치지 않고 뒤에 더한다. 휴대폰에
  /// 남은 파일은 아직 하지 않은 것만 차례로 실행한다.
  final List<String> versions;

  /// 저장한 내용은 넘기지 않는다.
  final void Function(String line) log;

  final DatabaseFactory? _factory;
  Future<Database>? _opening;

  /// 값은 SQL에 이어 붙이지 않고 [values]로 넘긴다.
  Future<Result<List<DatabaseRow>, DatabaseFailure>> read(
    String sql, [
    List<Object?> values = const [],
  ]) => _use('read', (db) => db.rawQuery(sql, values));

  /// 문제가 없으면 null이다. 부른 차례대로 끝난다.
  Future<DatabaseFailure?> write(
    String sql, [
    List<Object?> values = const [],
  ]) async => switch (await _use('write', (db) => db.execute(sql, values))) {
    Ok() => null,
    Failed(:final failure) => failure,
  };

  Future<void> close() async {
    await _use('close', (db) => db.close());
    _opening = null;
  }

  Future<Result<T, DatabaseFailure>> _use<T>(
    String what,
    Future<T> Function(Database db) work,
  ) async {
    try {
      return Ok(await work(await (_opening ??= _open())));
    } on Exception catch (cause) {
      // 예외의 글에는 SQL과 값이 들어 있어 종류만 남긴다.
      log('$what $name: ${cause.runtimeType}');
      return const Failed(DatabaseFailure());
    }
  }

  Future<Database> _open() async {
    try {
      return await (_factory ?? databaseFactory).openDatabase(
        name,
        options: OpenDatabaseOptions(
          version: versions.length,
          onCreate: (db, to) => _upgrade(db, 0, to),
          onUpgrade: _upgrade,
        ),
      );
    } on Object {
      // 다음에 쓸 때 다시 열어 본다.
      _opening = null;
      rethrow;
    }
  }

  Future<void> _upgrade(Database db, int from, int to) async {
    for (final sql in versions.sublist(from, to)) {
      await db.execute(sql);
    }
  }
}
