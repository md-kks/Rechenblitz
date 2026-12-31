import 'dart:ui' show SemanticsAction, SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) => GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);
const sheetKey = ValueKey('german-inline-letter-marking');
const submitKey = ValueKey('german-token-submit');
Finder target(GermanTask task, String letter) =>
    find.byKey(ValueKey('german-token-${task.id}-${task.choices.indexOf(letter)}'));

Future<void> reveal(WidgetTester tester, Finder target) async {
  if(target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(target, 100, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}
Future<void> tap(WidgetTester tester, Finder target) async {
  await reveal(tester,target);
  final visible=tester.getRect(target).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(visible.isEmpty,isFalse);
  await tester.tapAt(visible.center);
  await tester.pumpAndSettle();
}
void main() {
  test('12 original letter words retain case, exact vowel letters and unique positions', () {
    final tasks=GermanTaskCatalog.tasks.where((t)=>t.usesInlineLetterMarking).toList();
    expect(tasks,hasLength(12));
    for(final exercise in tasks){
      expect(exercise.prompt,exercise.choices.join());
      expect(exercise.instruction,contains('Selbstlautbuchstaben'));
      final vowels=exercise.choices.where((letter)=>RegExp(r'^[AEIOUaeiou]$').hasMatch(letter));
      expect(exercise.acceptedAnswers,unorderedEquals(vowels));
      expect(exercise.acceptsSelection(vowels),isTrue);
    }
    expect(task('g1-mark-vowels-maus').acceptedAnswers,['a','u']);
    expect(task('g1-mark-vowels-eis').acceptedAnswers,['E','i']);
    expect(task('g1-mark-vowels-auto').acceptedAnswers,['A','u','o']);
    expect(task('g1-mark-vowels-uhr').acceptedAnswers,['U']);
  });

  test('specific staged letters-not-sounds guidance for missing, extra and mixed selections', () {
    final maus=task('g1-mark-vowels-maus');
    final rose=task('g1-mark-vowels-rose');
    final kinds=[GermanMistakeKind.selectionMissing,GermanMistakeKind.selectionExtra,GermanMistakeKind.selectionSwap];
    final firsts=<String>{};
    final seconds=<String>{};
    for(final kind in kinds){
      final first=GermanSupportCatalog.firstHintForTask(maus,mistakeKind:kind);
      final second=GermanSupportCatalog.secondHintForTask(maus,mistakeKind:kind);
      expect(first,isNot(second));
      expect(second,isNot(contains('Maus')));
      firsts.add(first);seconds.add(second);
    }
    expect(firsts,hasLength(3));expect(seconds,hasLength(3));
    expect(GermanSupportCatalog.secondHintForTask(maus,mistakeKind:GermanMistakeKind.selectionMissing),contains('Doppellaut'));
    expect(GermanSupportCatalog.secondHintForTask(rose,mistakeKind:GermanMistakeKind.selectionMissing),isNot(contains('Doppellaut')));
  });

  testWidgets('own letter marks distinguish error types, restore and independent new word', (tester) async {
    tester.view.physicalSize=const Size(800,1400);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g1-mark-vowels-maus');
    final next=task('g1-mark-vowels-auto');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    final spoken = <String>[];
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.first,tasks:[first,next],speak:(text) async {spoken.add(text);},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    final semantics=tester.ensureSemantics();
    try{
      await tester.pumpWidget(screen());await tester.pumpAndSettle();
      expect(find.byKey(sheetKey),findsOneWidget);
      expect(find.text('Maus'),findsNothing);
      await tap(tester,find.byKey(const ValueKey('german-task-read-aloud')));
      expect(spoken.single,'${first.instruction} Maus');
      final letters=find.descendant(of:find.byKey(sheetKey),matching:find.byType(OutlinedButton));
      expect(letters,findsNWidgets(4));
      for(final letter in first.choices){
        final data=tester.getSemantics(target(first,letter)).getSemanticsData();
        expect(data.hasFlag(SemanticsFlag.isSelected),isFalse);
        expect(data.hasAction(SemanticsAction.tap),isTrue);
      }
      await tap(tester,target(first,'a'));
      final markText=tester.widget<Text>(find.descendant(of:target(first,'a'),matching:find.text('a')));
      expect(markText.style?.decoration,TextDecoration.underline);
      expect(tester.getSemantics(target(first,'a')).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isTrue);
      await tap(tester,find.byKey(submitKey));
      expect(draft?.currentLastMistakeKind,GermanMistakeKind.selectionMissing);
      expect(find.text('Fast richtig. Du hast noch nicht alle passenden Buchstaben markiert.'),findsOneWidget);
      expect(find.text(GermanSupportCatalog.firstHintForTask(first,mistakeKind:GermanMistakeKind.selectionMissing)),findsOneWidget);
      await tap(tester,target(first,'u'));
      await tap(tester,target(first,'M'));
      await tap(tester,find.byKey(submitKey));
      expect(draft?.currentLastMistakeKind,GermanMistakeKind.selectionExtra);
      expect(find.text('Fast richtig. Du hast auch Buchstaben markiert, die nicht dazugehören.'),findsOneWidget);
      final hint=GermanSupportCatalog.secondHintForTask(first,mistakeKind:GermanMistakeKind.selectionExtra);
      expect(find.text(hint),findsOneWidget);
      final saved=GermanRoundDraft.fromJson(draft!.toJson());
      await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
      await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
      expect(find.text(hint),findsOneWidget);
      expect(tester.getSemantics(target(first,'M')).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isTrue);
      await tap(tester,target(first,'M'));
      await tap(tester,find.byKey(submitKey));
      for(final letter in next.acceptedAnswers){await tap(tester,target(next,letter));}
      await tap(tester,find.byKey(submitKey));
      expect(completed?.taskResults.first.firstMistakeKind,GermanMistakeKind.selectionMissing);
      expect(completed?.taskResults.first.incorrectAttempts,2);
      expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
      expect(tester.takeException(),isNull);
    }finally{semantics.dispose();}
  });

  testWidgets('all five original letters remain visible and tappable at 320px 200 percent', (tester) async {
    tester.view.physicalSize=const Size(320,640);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g1-mark-vowels-ampel');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.first,tasks:[exercise],speak:(_) async {},
      sessionKind:GermanSessionKind.assessment,supportEnabled:false,onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    final rects=<Rect>[];
    for(final letter in exercise.choices){
      final button=target(exercise,letter);
      await reveal(tester,button);
      final paragraph=tester.renderObject<RenderParagraph>(find.descendant(of:button,matching:find.text(letter)));
      final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:0,extentOffset:letter.length));
      expect(boxes,isNotEmpty);
      expect(paragraph.maxLines,isNull);
      for(final box in boxes){
        expect(box.left,greaterThanOrEqualTo(-1));
        expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
        expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
      }
      final rect=tester.getRect(button);
      rects.add(rect);
      expect(rect.width,greaterThanOrEqualTo(48));
      expect(rect.height,greaterThanOrEqualTo(48));
    }
    for(var i=1;i<rects.length;i++){
      expect(rects[i].top,closeTo(rects.first.top,1));
      expect(rects[i].left,greaterThan(rects[i-1].left));
    }
    for(final letter in exercise.acceptedAnswers){await tap(tester,target(exercise,letter));}
    expect(find.text('Denkhinweis'),findsNothing);
    await tap(tester,find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });
}
