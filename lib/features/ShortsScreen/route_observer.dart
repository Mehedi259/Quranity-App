import 'package:flutter/material.dart';

/// Global RouteObserver — register this in GetMaterialApp's navigatorObservers.
/// Example:
///   GetMaterialApp(
///     navigatorObservers: [appRouteObserver],
///     ...
///   )
final RouteObserver<ModalRoute<void>> appRouteObserver =
RouteObserver<ModalRoute<void>>();