part of 'bible_pane_bloc.dart';

enum BiblePaneStatus {
  initial,
  loading,
  ready,
  error,
}

class BiblePaneState extends Equatable {
  const BiblePaneState._({
    required this.paneId,
    required this.status,
    required this.isSelectorOpen,
    required this.selectedRef,
    required this.content,
    required this.parallelOrder,
    required this.isNotSameBookChapter,
    required this.error,
    required this.dMode,
    required this.verseCount,
    required this.repoType,
    this.selectedWord,
  });

  factory BiblePaneState({
    required int paneId,
    BiblePaneStatus status = BiblePaneStatus.initial,
    bool isSelectorOpen = true,
    BibleRef? reference,
    ParallelBibleConfig content = ParallelBibleConfig.empty,
    List<BibleId> parallelOrder = const [],
    bool isNotSameBookChapter = false,
    Failure? error,
    required DisplayMode dMode,
    int? verseCount,
    BibleRepositoryType repoType = BibleRepositoryType.localDatabase,
    VerseSpan? selectedWord,
  }) {
    return BiblePaneState._(
      paneId: paneId,
      status: status,
      isSelectorOpen: isSelectorOpen,
      selectedRef: reference,
      content: content,
      parallelOrder: parallelOrder,
      isNotSameBookChapter: isNotSameBookChapter,
      error: error,
      dMode: dMode,
      verseCount: verseCount,
      repoType: repoType,
      selectedWord: selectedWord,
    );
  }

  final int paneId;
  final BiblePaneStatus status;
  final bool isSelectorOpen;
  final BibleRef? selectedRef;
  final ParallelBibleConfig content;
  final List<BibleId> parallelOrder;
  final bool isNotSameBookChapter;
  final Failure? error;
  final DisplayMode dMode;
  final int? verseCount;
  final BibleRepositoryType repoType;
  final VerseSpan? selectedWord;

  List<BibleId> get openedBiblesIds => content.bibleIds.toList();

  BiblePaneState copyWith({
    int Function()? paneId,
    BiblePaneStatus Function()? status,
    bool? isSelectorOpen,
    BibleRef Function()? reference,
    ParallelBibleConfig Function()? content,
    List<BibleId> Function()? parallelOrder,
    bool Function()? isNotSameBookChapter,
    Failure? Function()? error,
    DisplayMode Function()? dMode,
    int? Function()? verseCount,
    BibleRepositoryType Function()? repoType,
    VerseSpan? Function()? selectedWord,
  }) {
    return BiblePaneState(
      paneId: paneId != null ? paneId() : this.paneId,
      status: status != null ? status() : this.status,
      isSelectorOpen: isSelectorOpen ?? this.isSelectorOpen,
      reference: reference != null ? reference() : this.selectedRef,
      content: content != null ? content() : this.content,
      parallelOrder:
          parallelOrder != null ? parallelOrder() : this.parallelOrder,
      isNotSameBookChapter: isNotSameBookChapter != null
          ? isNotSameBookChapter()
          : this.isNotSameBookChapter,
      error: error != null ? error() : this.error,
      dMode: dMode != null ? dMode() : this.dMode,
      verseCount: verseCount != null ? verseCount() : this.verseCount,
      repoType: repoType != null ? repoType() : this.repoType,
      selectedWord: selectedWord != null ? selectedWord() : this.selectedWord,
    );
  }

  @override
  List<Object?> get props => [
        paneId,
        status,
        isSelectorOpen,
        selectedRef,
        content,
        parallelOrder,
        isNotSameBookChapter,
        error,
        dMode,
        verseCount,
        repoType,
        selectedWord,
      ];
}
