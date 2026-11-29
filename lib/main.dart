import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_form_builder/flutter_form_builder.dart';

void main() => runApp(MyApp());

class MyApp extends StatelessWidget {
  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sprayers App',
      theme: ThemeData(
        primarySwatch: Colors.green,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        brightness: Brightness.light,
      ),
      home: MyHomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class MyHomePage extends StatefulWidget {
  MyHomePage({Key? key}) : super(key: key);
  final String title = "Sprayer Mods";
  final List<BluetoothDevice> availableDevices = <BluetoothDevice>[];
  final String uuid = "F40669E67AD9";
  final bool start = true;

  @override
  _MyHomePageState createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  BluetoothConnection? connectedDevice;
  StreamSubscription<BluetoothDiscoveryResult>? _streamSubscription;
  List<BluetoothDiscoveryResult> results =
      List<BluetoothDiscoveryResult>.empty(growable: true);
  List<BluetoothDiscoveryResult> resultsFinal =
      List<BluetoothDiscoveryResult>.empty(growable: true);
  bool isDiscovering = false;

  _MyHomePageState();

  //@override
  void initState() {
    super.initState();
    isDiscovering = widget.start;
    if (isDiscovering) {
      _startDiscovery();
    }
  }

  void _startDiscovery() {
    _streamSubscription =
        FlutterBluetoothSerial.instance.startDiscovery().listen((r) {
      setState(() {
        final existingIndex = results.indexWhere(
            (element) => element.device.address == r.device.address);
        if (existingIndex >= 0)
          results[existingIndex] = r;
        else
          results.add(r);
      });
    });

    _streamSubscription!.onDone(() {
      setState(() {
        resultsFinal = results;
        isDiscovering = false;
      });
    });
  }

  void _restartDiscovery() {
    setState(() {
      _streamSubscription?.cancel();
      results.clear();
      isDiscovering = true;
    });
    _startDiscovery();
  }

  @override
  void dispose() {
    // Avoid memory leak (`setState` after dispose) and cancel discovery
    _streamSubscription?.cancel();

    super.dispose();
  }

  ListView _listBluetoothDevices() {
    List<Container> containers = <Container>[];
    containers.add(
      Container(
        height: 45,
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                children: <Widget>[
                  Text("Restart"),
                ],
              ),
            ),
            ElevatedButton(
              style: TextButton.styleFrom(
                primary: Colors.green,
                onSurface: Colors.black,
              ),
              child: Text(
                'Restart',
                style: TextStyle(color: Colors.black),
              ),
              onPressed: _restartDiscovery,
            ),
          ],
        ),
      ),
    );
    for (BluetoothDiscoveryResult result in resultsFinal) {
      containers.add(
        Container(
          height: 45,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  children: <Widget>[
                    Text(result.device.name.toString()),
                    Text(result.device.address.toString()),
                  ],
                ),
              ),
              ElevatedButton(
                  style: TextButton.styleFrom(
                    primary: Colors.green,
                    onSurface: Colors.black,
                  ),
                  child: Text(
                    'Connect',
                    style: TextStyle(color: Colors.black),
                  ),
                  onPressed: () async {
                    try {
                      final connection = await BluetoothConnection.toAddress(
                          result.device.address.toString());
                      connectedDevice = connection;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) =>
                                MyConnectPage(connectedDevice)),
                      );
                    } catch (e) {
                      throw e;
                    }
                  })
            ],
          ),
        ),
      );
    }

    return ListView(padding: const EdgeInsets.all(8), children: <Widget>[
      ...containers,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: Text("Sprayer Mods App"),
        ),
        body: _listBluetoothDevices());
  }
}

// new page after connect

class MyConnectPage extends StatefulWidget {
  final String title = "Sprayer Mods";
  final BluetoothConnection? connectedDevice;
  final rcvController = TextEditingController();

  MyConnectPage(this.connectedDevice);

  @override
  _ConnectedPage createState() => _ConnectedPage();
}

class _ConnectedPage extends State<MyConnectPage> {
  String _stateMessage = "";
  String _cameraSelection = "1";
  Map<String, String> jsonMapping = {
    'NumOfCameras': '0',
    'NumOfSolenoids': "0",
    'NumOfEthRelays': '0',
    'UseCamera': 'False',
    'HeightFromGND': '0'
  };

  void _receiveMessages() async {
    widget.connectedDevice?.input?.listen((Uint8List data) {
      setState(() {
        _stateMessage = ascii.decode(data);
      });
    });
  }

  @override
  void initState() {
    super.initState();
    _receiveMessages();
  }

  ListView _deviceCharacteristicsPage() {
    List<Container> containers = <Container>[];

    containers.add(
      Container(
        child: ElevatedButton(
            child: Text(
              'Send Message',
              style: TextStyle(color: Colors.black),
            ),
            onPressed: () {
              List<int> list = "Message from flutter app!".codeUnits;
              Uint8List data = Uint8List.fromList(list);
              widget.connectedDevice?.output.add(data);
            }),
      ),
    );
    containers.add(
      Container(
        child: RichText(
            text: TextSpan(
          text: _stateMessage,
          style: DefaultTextStyle.of(context).style,
        )),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(8),
      children: <Widget>[
        ...containers,
      ],
    );
  }

  ListView _formPage() {
    List<Container> containers = <Container>[];
    containers.add(
      Container(
        width: double.infinity,
        height: 400,
        alignment: Alignment.center,
        child: Column(
          children: <Widget>[
            // number of cameras
            Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
              Text(
                "Number of Cameras",
                style: TextStyle(fontSize: 20),
              ),
              Container(width: 8),
              DropdownButton<String>(
                value: jsonMapping["NumOfCameras"],
                icon: const Icon(Icons.arrow_downward_sharp),
                elevation: 16,
                style: const TextStyle(color: Colors.green),
                onChanged: (String? newValue) {
                  setState(() {
                    jsonMapping["NumOfCameras"] = newValue!;
                  });
                },
                items: <String>["0", "1", "2", "3", "4", "5", "6", "7", "8"]
                    .map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(
                      value,
                      style: TextStyle(fontSize: 20),
                    ),
                  );
                }).toList(),
              )
            ]),
            // number of solenoids
            Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
              Text(
                "Number of Solenoids",
                style: TextStyle(fontSize: 20),
              ),
              Container(width: 8),
              DropdownButton<String>(
                value: jsonMapping["NumOfSolenoids"],
                icon: const Icon(Icons.arrow_downward_sharp),
                elevation: 16,
                style: const TextStyle(color: Colors.green),
                onChanged: (String? newValue) {
                  setState(() {
                    jsonMapping["NumOfSolenoids"] = newValue!;
                  });
                },
                items: <String>["0", "1", "2", "3", "4", "5", "6", "7", "8"]
                    .map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(
                      value,
                      style: TextStyle(fontSize: 20),
                    ),
                  );
                }).toList(),
              )
            ]),
            // number of Ethernet Relays
            Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
              Text(
                "Number of Relays",
                style: TextStyle(fontSize: 20),
              ),
              Container(width: 8),
              DropdownButton<String>(
                value: jsonMapping["NumOfEthRelays"],
                icon: const Icon(Icons.arrow_downward_sharp),
                elevation: 16,
                style: const TextStyle(color: Colors.green),
                onChanged: (String? newValue) {
                  setState(() {
                    jsonMapping["NumOfEthRelays"] = newValue!;
                  });
                },
                items: <String>["0", "1", "2", "3", "4", "5", "6", "7", "8"]
                    .map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(
                      value,
                      style: TextStyle(fontSize: 20),
                    ),
                  );
                }).toList(),
              )
            ]),
            // Use Camera True/False
            Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
              Text(
                "Use camera",
                style: TextStyle(fontSize: 20),
              ),
              Container(width: 8),
              DropdownButton<String>(
                value: jsonMapping["UseCamera"],
                icon: const Icon(Icons.arrow_downward_sharp),
                elevation: 16,
                style: const TextStyle(color: Colors.green),
                onChanged: (String? newValue) {
                  setState(() {
                    jsonMapping["UseCamera"] = newValue!;
                  });
                },
                items: <String>["False", "True"]
                    .map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(
                      value,
                      style: TextStyle(fontSize: 20),
                    ),
                  );
                }).toList(),
              )
            ]),
            // Height From Ground
            Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
              Text(
                "Height from ground",
                style: TextStyle(fontSize: 20),
              ),
              Container(width: 8),
              DropdownButton<String>(
                value: jsonMapping["HeightFromGND"],
                icon: const Icon(Icons.arrow_downward_sharp),
                elevation: 16,
                style: const TextStyle(color: Colors.green),
                onChanged: (String? newValue) {
                  setState(() {
                    jsonMapping["HeightFromGND"] = newValue!;
                  });
                },
                items: <String>["0", "1", "2", "3", "4", "5", "6", "7", "8"]
                    .map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(
                      value,
                      style: TextStyle(fontSize: 20),
                    ),
                  );
                }).toList(),
              )
            ]),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
              ElevatedButton(
                  child: Text(
                    'Set Configuration',
                    style: TextStyle(color: Colors.black),
                  ),
                  onPressed: () {
                    Iterable<String> dataIter = jsonMapping.values;
                    List<String> dataStr = dataIter.toList();
                    List<int> dataConfig = dataStr.join(",").codeUnits;
                    Uint32List config = Uint32List.fromList(dataConfig);
                    widget.connectedDevice?.output
                        .add(Uint8List.fromList(config));
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) =>
                                DeviceRunningPage(widget.connectedDevice)));
                  }),
            ]),
          ],
        ),
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        ...containers,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Connected"),
      ),
      body: _formPage(),
    );
  }
}

class DeviceRunningPage extends StatefulWidget {
  final BluetoothConnection? connectedDevice;

  DeviceRunningPage(this.connectedDevice);

  @override
  _DeviceRunning createState() => _DeviceRunning();
}

class _DeviceRunning extends State<DeviceRunningPage> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Device Running"),
      ),
    );
  }
}
