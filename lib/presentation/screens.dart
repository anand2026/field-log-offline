import 'package:flutter/material.dart';
import '../domain/visits.dart';
import 'log_controller.dart';

const ink = Color(0xff112f31),
    teal = Color(0xff006c5e),
    mint = Color(0xffbff4d6),
    paper = Color(0xfff4f6f3);
final logTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: teal,
    primary: teal,
    onSurface: ink,
    surface: paper,
  ),
  scaffoldBackgroundColor: paper,
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 17,
        fontWeight: FontWeight.bold,
      ),
    ),
  ),
);

extension OutcomeStyle on Outcome {
  String get label =>
      ['Order placed', 'Follow up', 'No interest', 'Shop closed'][index];
  IconData get icon => [
    Icons.shopping_bag_outlined,
    Icons.event_repeat,
    Icons.remove_circle_outline,
    Icons.lock_outline,
  ][index];
  Color get color => [
    teal,
    const Color(0xff4256ae),
    const Color(0xffa64331),
    const Color(0xff616770),
  ][index];
}

class Today extends StatelessWidget {
  final LogController log;
  const Today(this.log, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: log,
    builder: (context, _) {
      final count = log.visits.length;
      final pending = log.visits.where((v) => !v.synced).length;
      final status = log.simulated
          ? 'Offline demo'
          : !log.online
          ? 'Offline'
          : log.busy
          ? 'Syncing…'
          : log.queued > 0
          ? 'Retry sync'
          : 'Online';
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 14),
                child: Row(
                  children: [
                    const Icon(Icons.layers_rounded, color: teal, size: 28),
                    const SizedBox(width: 8),
                    const Text(
                      'Field Log',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                        letterSpacing: -.6,
                      ),
                    ),
                    const Spacer(),
                    Flexible(
                      flex: 3,
                      child: TextButton.icon(
                        onPressed: log.simulated
                            ? log.toggleSimulation
                            : log.retry,
                        icon: Icon(
                          log.online
                              ? Icons.cloud_done_outlined
                              : Icons.cloud_off_outlined,
                          size: 18,
                        ),
                        label: Text(status),
                      ),
                    ),
                    IconButton(
                      tooltip: log.simulated
                          ? 'End offline demo'
                          : 'Simulate offline',
                      onPressed: log.toggleSimulation,
                      icon: Icon(
                        log.simulated ? Icons.wifi_off : Icons.tune_rounded,
                      ),
                    ),
                  ],
                ),
              ),
              if (MediaQuery.sizeOf(context).height > 530)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: ink,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          MaterialLocalizations.of(
                            context,
                          ).formatFullDate(DateTime.now()),
                          style: const TextStyle(
                            color: mint,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Today’s visits',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            letterSpacing: -1,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            for (final item in [
                              (count, 'Total'),
                              (count - pending, 'Synced'),
                              (pending, 'Pending'),
                            ])
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.$1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      item.$2,
                                      style: const TextStyle(color: mint),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              if (log.failed)
                TextButton(
                  onPressed: log.refresh,
                  child: const Text('Could not read visits. Try again'),
                ),
              if (!log.online || log.queued > pending)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                  child: Text(
                    !log.online
                        ? 'Saved on this phone. Sync resumes when online.'
                        : '${log.queued} pending across all days.',
                  ),
                ),
              Expanded(
                child: log.loading
                    ? const Center(child: CircularProgressIndicator())
                    : count == 0
                    ? Center(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              const CircleAvatar(
                                radius: 36,
                                backgroundColor: mint,
                                child: Icon(
                                  Icons.storefront_outlined,
                                  size: 36,
                                  color: teal,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                log.failed
                                    ? 'Visits unavailable'
                                    : 'No visits yet today',
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (!log.failed)
                                const Text(
                                  'Log your first stop, even without signal.',
                                ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          await log.refresh();
                          await log.retry();
                        },
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                          itemCount: count,
                          itemBuilder: (_, i) => VisitCard(log.visits[i]),
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => LogForm(log)),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Log visit'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class VisitCard extends StatelessWidget {
  final Visit visit;
  const VisitCard(this.visit, {super.key});
  @override
  Widget build(BuildContext context) {
    final outcome = visit.outcome;
    final color = visit.synced ? teal : const Color(0xff905309);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: outcome.color.withValues(alpha: .09),
                child: Icon(outcome.icon, color: outcome.color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visit.shop,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      outcome.label,
                      style: TextStyle(
                        color: outcome.color,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                TimeOfDay.fromDateTime(visit.time).format(context),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          if (visit.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(visit.note),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                visit.synced ? Icons.cloud_done_outlined : Icons.schedule,
                size: 16,
                color: color,
              ),
              const SizedBox(width: 6),
              Text(
                visit.synced ? 'Synced' : 'Pending sync',
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class LogForm extends StatefulWidget {
  final LogController log;
  const LogForm(this.log, {super.key});
  @override
  State<LogForm> createState() => _LogFormState();
}

class _LogFormState extends State<LogForm> {
  final shop = TextEditingController(), note = TextEditingController();
  Outcome? outcome;
  bool saving = false, validate = false;
  String? error;

  @override
  void dispose() {
    shop.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (saving) return;
    setState(() {
      validate = true;
      error = null;
    });
    if (shop.text.trim().isEmpty || outcome == null) return;
    setState(() => saving = true);
    try {
      await widget.log.save(shop.text, outcome!, note.text);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = 'Could not save on this phone. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      appBar: AppBar(
        title: const Text(
          'Log visit',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: saving,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Heading('Shop name'),
              TextField(
                controller: shop,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) {
                  if (validate) setState(() {});
                },
                decoration: InputDecoration(
                  hintText: 'Enter shop name',
                  errorText: validate && shop.text.trim().isEmpty
                      ? 'Enter a shop name'
                      : null,
                ),
              ),
              const SizedBox(height: 24),
              const Heading('Outcome'),
              for (final item in Outcome.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: item == outcome ? teal : Colors.transparent,
                      ),
                    ),
                    tileColor: item == outcome ? mint : Colors.white,
                    leading: Icon(item.icon, color: item.color),
                    title: Text(item.label),
                    trailing: Icon(
                      item == outcome
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                      color: item == outcome ? teal : Colors.black26,
                    ),
                    onTap: () => setState(() => outcome = item),
                  ),
                ),
              if (validate && outcome == null)
                const Text(
                  'Select an outcome',
                  style: TextStyle(color: Colors.red),
                ),
              const SizedBox(height: 16),
              const Heading('Note (optional)'),
              TextField(
                controller: note,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Anything to remember?',
                ),
              ),
              const SizedBox(height: 24),
              if (error != null) Text(error!),
              FilledButton(
                onPressed: saving ? null : submit,
                child: Text(saving ? 'Saving…' : 'Save visit'),
              ),
              const SizedBox(height: 12),
              const Text(
                'Saves on this phone first, even offline.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class Heading extends StatelessWidget {
  final String text;
  const Heading(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
    ),
  );
}
