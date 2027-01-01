import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import '../application/state/place_search_notifier.dart';
import '../application/state/place_search_state.dart';
import '../domain/entity/return_place.dart';
import 'parts/near_places.dart';
import 'parts/place_row.dart';
import 'parts/quiet_note.dart';
import 'parts/recent_words_list.dart';
import 'parts/search_header.dart';

/// 반납할 곳을 고르면 기억해 두고 닫는다. 못 찾아도 반납은 할 수 있다.
class PlaceSearchView extends ConsumerStatefulWidget {
  const PlaceSearchView({required this.onClose, super.key});
  final VoidCallback onClose;

  @override
  ConsumerState<PlaceSearchView> createState() => _PlaceSearchViewState();
}

class _PlaceSearchViewState extends ConsumerState<PlaceSearchView> {
  final _text = TextEditingController();

  PlaceSearchNotifier get _notifier => ref.read(placeSearchProvider.notifier);

  void _choose(ReturnPlace place) {
    _notifier.choose(place);
    widget.onClose();
  }

  void _pick(String word) {
    _text.text = word;
    _notifier.searchNow(word);
  }

  void _clear() {
    _text.clear();
    _notifier.type('');
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(placeSearchProvider);
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReadingWidth(
            max: ReadingWidth.list,
            child: SearchHeader(
              controller: _text,
              onChanged: _notifier.type,
              onClear: _clear,
              onClose: widget.onClose,
            ),
          ),
          SizedBox(
            height: 3,
            child: state is Searching
                ? ExcludeSemantics(
                    child: LinearProgressIndicator(
                      color: Theme.of(context).colorScheme.tertiary,
                    ),
                  )
                : null,
          ),
          Expanded(
            child: switch (state) {
              NoWord() => _Scroll(
                children: [
                  NearPlaces(onChoose: _choose),
                  RecentWordsList(onPick: _pick),
                ],
              ),
              Searching(shown: final found?) || Found(shown: final found?) =>
                _Places(found.places, onChoose: _choose),
              Searching() => _Scroll(
                children: [
                  Semantics(
                    liveRegion: true,
                    child: QuietNote(l10n.placeSearching),
                  ),
                ],
              ),
              Found(:final word) => OutcomeLayout(
                picture: const Icon(Icons.search),
                title: l10n.placeNoneTitle(word),
                body: l10n.placeNoneBody,
              ),
              SearchFailed() => OutcomeLayout(
                picture: const Icon(Icons.cloud_off),
                title: l10n.placeFailedTitle,
                body: l10n.placeFailedBody,
                actions: [
                  MainButton(l10n.placeRetry, onPressed: _notifier.retry),
                ],
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _Places extends StatelessWidget {
  const _Places(this.places, {required this.onChoose});
  final List<ReturnPlace> places;
  final ValueChanged<ReturnPlace> onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      liveRegion: true,
      label: l10n.placeCount(places.length),
      child: _Scroll(
        children: [
          for (final place in places)
            PlaceRow(place, onTap: () => onChoose(place)),
          QuietNote(l10n.placeSample),
        ],
      ),
    );
  }
}

/// 목록을 밀면 키보드를 내려 가린 곳을 보여 준다.
class _Scroll extends StatelessWidget {
  const _Scroll({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: LargeTextBar(
      builder: (controller) => ListView(
        controller: controller,
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          for (final child in children)
            ReadingWidth(max: ReadingWidth.list, child: child),
        ],
      ),
    ),
  );
}
