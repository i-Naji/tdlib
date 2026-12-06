// Minimal TDLib example: starts TDLib, creates a client, sends the TDLib
// parameters when asked, and shows the authorization state. Runs on every
// platform, the web included.
//
// Run with your API credentials from https://my.telegram.org:
//   flutter run --dart-define=API_ID=12345 --dart-define=API_HASH=abcdef...

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tdlib/td_lifecycle.dart';
import 'package:tdlib/tdlib.dart' as td;

const apiId = int.fromEnvironment('API_ID');
const apiHash = String.fromEnvironment('API_HASH');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tdlib = await td.Tdlib.start();
  TdLifecycle(tdlib);
  final client = tdlib.createClient();
  runApp(MyApp(client: client));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.client});

  final td.TdClient client;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TDLib example',
      theme: ThemeData(useMaterial3: true),
      home: StatusPage(client: client),
    );
  }
}

class StatusPage extends StatefulWidget {
  const StatusPage({super.key, required this.client});

  final td.TdClient client;

  @override
  State<StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<StatusPage> {
  StreamSubscription<td.AuthorizationState>? _sub;
  String _state = 'starting…';

  @override
  void initState() {
    super.initState();
    _sub = widget.client.authorizationStates.listen(_onState);
  }

  Future<void> _onState(td.AuthorizationState state) async {
    setState(() => _state = state.getConstructor());
    if (state is td.AuthorizationStateWaitTdlibParameters) {
      // tdweb keeps its database in IndexedDB, under its own directories.
      final (database, files) = switch (widget.client.tdlib.transport) {
        final td.TdwebTransport web => (
          web.databaseDirectory,
          web.filesDirectory,
        ),
        _ => await getApplicationSupportDirectory().then(
          (dir) => ('${dir.path}/tdlib', '${dir.path}/tdlib_files'),
        ),
      };
      try {
        await widget.client.api.setTdlibParameters(
          databaseDirectory: database,
          filesDirectory: files,
          databaseEncryptionKey: '',
          useFileDatabase: true,
          useChatInfoDatabase: true,
          useMessageDatabase: true,
          apiId: apiId,
          apiHash: apiHash,
          systemLanguageCode: 'en',
          deviceModel: 'Flutter',
          applicationVersion: '1.0',
        );
      } on td.TdException catch (e) {
        setState(() => _state = 'setTdlibParameters failed: ${e.message}');
      }
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TDLib ${td.tdlibVersion}')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Client ${widget.client.id}'),
              const SizedBox(height: 12),
              Text(_state, style: Theme.of(context).textTheme.titleMedium),
              if (apiId == 0)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'Pass --dart-define=API_ID=… and API_HASH=… '
                    'to log in.',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
