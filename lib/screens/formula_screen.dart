import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/verb.dart';
import '../providers/verb_provider.dart';
import '../services/conjugator.dart';
import '../widgets/common.dart';
import '../widgets/furigana.dart';

/// '변형 공식' 탭: 1단·5단·불규칙 동사의 활용 공식을 표로 보여 준다.
/// 위쪽 탭을 누르거나 좌우로 밀어 그룹을 바꾼다.
class FormulaScreen extends StatelessWidget {
  const FormulaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('변형 공식'),
          actions: const [ReadingToggleButton()],
          bottom: const TabBar(
            tabs: [
              Tab(text: '1단 동사'),
              Tab(text: '5단 동사'),
              Tab(text: '불규칙 동사'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _RuleTable(group: VerbGroup.ichidan),
            _RuleTable(group: VerbGroup.godan),
            _IrregularTable(),
          ],
        ),
      ),
    );
  }
}

/// 공식 한 줄: 변형 형태, 공식, 예시 동사(예시는 활용 엔진이 만든다)
class _Rule {
  final String label;
  final String formula;
  final Verb example;
  final FormType form;
  const _Rule(this.label, this.formula, this.example, this.form);
}

Verb _verb(String text, String reading, VerbGroup group, String ending) => Verb(
  id: 0,
  text: text,
  reading: reading,
  meaning: '',
  group: group,
  ending: ending,
);

final _taberu = _verb('食べる', 'たべる', VerbGroup.ichidan, 'る');
final _kaku = _verb('書く', 'かく', VerbGroup.godan, 'く');

/// て형·た형의 어미별 예시 (う·つ·る / ぬ·ぶ·む / く / ぐ / す)
final _kau = _verb('買う', 'かう', VerbGroup.godan, 'う');
final _yomu = _verb('読む', 'よむ', VerbGroup.godan, 'む');
final _oyogu = _verb('泳ぐ', 'およぐ', VerbGroup.godan, 'ぐ');
final _hanasu = _verb('話す', 'はなす', VerbGroup.godan, 'す');

final _ichidanRules = [
  _Rule('ます형', '어간 + ます', _taberu, FormType.masu),
  _Rule('ない형', '어간 + ない', _taberu, FormType.nai),
  _Rule('て형·た형', '어간 + て / た', _taberu, FormType.te),
  _Rule('가능형', '어간 + られる', _taberu, FormType.potential),
  _Rule('의지형', '어간 + よう', _taberu, FormType.volitional),
  _Rule('명령형', '어간 + ろ', _taberu, FormType.imperative),
  _Rule('가정형', '어간 + れば', _taberu, FormType.conditional),
  _Rule('수동형', '어간 + られる', _taberu, FormType.passive),
  _Rule('사역형', '어간 + させる', _taberu, FormType.causative),
  _Rule('사역수동형', '어간 + させられる', _taberu, FormType.causativePassive),
  _Rule('희망형', '어간 + たい', _taberu, FormType.desire),
  _Rule('부정과거형', '어간 + なかった', _taberu, FormType.negativePast),
];

final _godanRules = [
  _Rule('ます형', 'い단 + ます', _kaku, FormType.masu),
  _Rule('ない형', 'あ단 + ない', _kaku, FormType.nai),
  _Rule('て형·た형', 'う·つ·る → って / った', _kau, FormType.te),
  _Rule('', 'ぬ·ぶ·む → んで / んだ', _yomu, FormType.te),
  _Rule('', 'く → いて / いた', _kaku, FormType.te),
  _Rule('', 'ぐ → いで / いだ', _oyogu, FormType.te),
  _Rule('', 'す → して / した', _hanasu, FormType.te),
  _Rule('가능형', 'え단 + る', _kaku, FormType.potential),
  _Rule('의지형', 'お단 + う', _kaku, FormType.volitional),
  _Rule('명령형', 'え단', _kaku, FormType.imperative),
  _Rule('가정형', 'え단 + ば', _kaku, FormType.conditional),
  _Rule('수동형', 'あ단 + れる', _kaku, FormType.passive),
  _Rule('사역형', 'あ단 + せる', _kaku, FormType.causative),
  _Rule('사역수동형', 'あ단 + される (줄임형)', _kaku, FormType.causativePassive),
  _Rule('', 'あ단 + せられる (긴 형태)', _kaku, FormType.causativePassive),
  _Rule('희망형', 'い단 + たい', _kaku, FormType.desire),
  _Rule('부정과거형', 'あ단 + なかった', _kaku, FormType.negativePast),
];

/// 1단·5단 공식 표: 변형 형태 | 공식 | 예시
class _RuleTable extends StatelessWidget {
  const _RuleTable({required this.group});
  final VerbGroup group;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = groupColors(context, group);
    final ruby = context.watch<VerbProvider>().showReading;
    final godan = group == VerbGroup.godan;
    final rules = godan ? _godanRules : _ichidanRules;
    final base = godan ? _kaku : _taberu;
    const conjugator = Conjugator();
    final cellStyle = theme.textTheme.bodyMedium?.copyWith(
      color: colors.foreground,
    );

    /// 예시 칸. て형·た형은 '書いて / 書いた'처럼 둘 다 보여 준다.
    /// 사역수동 긴 형태(書かせられる)는 엔진이 줄임형을 내므로 따로 만든다.
    Widget example(_Rule r) {
      Conjugation? c = conjugator.conjugate(r.example, r.form);
      if (godan && r.formula.contains('せられる')) {
        final a = conjugator.conjugate(r.example, FormType.causative)!;
        c = Conjugation(
          '${a.text.substring(0, a.text.length - 1)}られる',
          '${a.reading.substring(0, a.reading.length - 1)}られる',
        );
      }
      if (c == null) return const SizedBox.shrink();
      final ta = r.form == FormType.te
          ? conjugator.conjugate(r.example, FormType.ta)
          : null;
      return Text.rich(
        TextSpan(
          children: [
            furiganaSpan(
              context,
              c.text,
              c.reading,
              style: cellStyle,
              showRuby: ruby,
            ),
            if (ta != null) ...[
              const TextSpan(text: ' / '),
              furiganaSpan(
                context,
                ta.text,
                ta.reading,
                style: cellStyle,
                showRuby: ruby,
              ),
            ],
          ],
        ),
        style: cellStyle,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _Caption(
          text:
              '${groupLabel(group)}동사 (예: ${base.text}) — '
              '${godan ? 'あ·い·え·お단은 어미(く)를 그 단의 글자(か·き·け·こ)로 바꾼 것' : '어간은 끝의 る를 뗀 부분(食べ)'}',
          color: colors.foreground,
        ),
        const SizedBox(height: 8),
        _ColoredTable(
          colors: colors,
          header: const ['변형 형태', '공식', '예시'],
          widths: const {
            0: FlexColumnWidth(2.2),
            1: FlexColumnWidth(3.6),
            2: FlexColumnWidth(3.2),
          },
          rows: [
            for (final r in rules)
              [
                Text(
                  r.label,
                  style: cellStyle?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(r.formula, style: cellStyle),
                example(r),
              ],
          ],
        ),
        if (godan) ...[
          const SizedBox(height: 8),
          _Caption(text: '예외: 行く의 て형·た형은 行って / 行った', color: colors.foreground),
        ],
      ],
    );
  }
}

/// 불규칙 동사 표: 변형 형태 | する | 来る
class _IrregularTable extends StatelessWidget {
  const _IrregularTable();

  static const _forms = [
    ('ます형', FormType.masu),
    ('ない형', FormType.nai),
    ('て형·た형', FormType.te),
    ('가능형', FormType.potential),
    ('의지형', FormType.volitional),
    ('명령형', FormType.imperative),
    ('가정형', FormType.conditional),
    ('수동형', FormType.passive),
    ('사역형', FormType.causative),
    ('사역수동형', FormType.causativePassive),
    ('희망형', FormType.desire),
    ('부정과거형', FormType.negativePast),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = groupColors(context, VerbGroup.irregular);
    final ruby = context.watch<VerbProvider>().showReading;
    const conjugator = Conjugator();
    final suru = _verb('する', 'する', VerbGroup.irregular, 'る');
    final kuru = _verb('来る', 'くる', VerbGroup.irregular, 'る');
    final cellStyle = theme.textTheme.bodyMedium?.copyWith(
      color: colors.foreground,
    );

    Widget cell(Verb v, FormType f) {
      final c = conjugator.conjugate(v, f)!;
      final ta = f == FormType.te ? conjugator.conjugate(v, FormType.ta) : null;
      return Text.rich(
        TextSpan(
          children: [
            furiganaSpan(
              context,
              c.text,
              c.reading,
              style: cellStyle,
              showRuby: ruby,
            ),
            if (ta != null) ...[
              const TextSpan(text: ' / '),
              furiganaSpan(
                context,
                ta.text,
                ta.reading,
                style: cellStyle,
                showRuby: ruby,
              ),
            ],
            // 명령형은 문어체 せよ도 함께 적는다.
            if (v.text == 'する' && f == FormType.imperative)
              const TextSpan(text: ' (せよ)'),
          ],
        ),
        style: cellStyle,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _Caption(
          text: '불규칙 동사는 する와 来る 두 개뿐. 来る는 형태마다 읽기(き·こ·く)가 바뀐다.',
          color: colors.foreground,
        ),
        const SizedBox(height: 8),
        _ColoredTable(
          colors: colors,
          header: const ['변형 형태', 'する', '来る'],
          widths: const {
            0: FlexColumnWidth(2.2),
            1: FlexColumnWidth(3.2),
            2: FlexColumnWidth(3.6),
          },
          rows: [
            for (final (label, f) in _forms)
              [
                Text(
                  label,
                  style: cellStyle?.copyWith(fontWeight: FontWeight.bold),
                ),
                cell(suru, f),
                cell(kuru, f),
              ],
          ],
        ),
        const SizedBox(height: 8),
        _Caption(
          text: '勉強する처럼 명사 + する로 된 동사도 する와 똑같이 활용한다.',
          color: colors.foreground,
        ),
      ],
    );
  }
}

/// 그룹 색으로 칠한 표. 머리줄은 진한 색, 나머지 줄은 옅은 그룹 색.
class _ColoredTable extends StatelessWidget {
  const _ColoredTable({
    required this.colors,
    required this.header,
    required this.widths,
    required this.rows,
  });

  final GroupColors colors;
  final List<String> header;
  final Map<int, TableColumnWidth> widths;
  final List<List<Widget>> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = colors.foreground.withValues(alpha: 0.15);
    Widget pad(Widget w) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: w,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Table(
        columnWidths: widths,
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        border: TableBorder(
          horizontalInside: BorderSide(color: line),
          verticalInside: BorderSide(color: line),
        ),
        children: [
          TableRow(
            decoration: BoxDecoration(color: colors.foreground),
            children: [
              for (final h in header)
                pad(
                  Text(
                    h,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.background,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          for (final r in rows)
            TableRow(
              decoration: BoxDecoration(color: colors.background),
              children: [for (final c in r) pad(c)],
            ),
        ],
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
  );
}
