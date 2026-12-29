import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/place_search/ui/place_search_view.dart';

/// 주행 화면 위에 뜬다. 고른 곳은 주행 화면이 상태에서 읽는다.
class PlaceSearchPage extends StatelessWidget {
  const PlaceSearchPage({super.key});

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: PlaceSearchView(onClose: () => context.pop()));
}
