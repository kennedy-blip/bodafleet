import 'package:flutter/material.dart';
import 'package:bodafleet/storage/store.dart';
import 'package:bodafleet/screens/home.dart';
Future<void> main() async { WidgetsFlutterBinding.ensureInitialized(); final s=FleetStore(); await s.init(); runApp(BodaFleet(store:s)); }
class BodaFleet extends StatelessWidget {const BodaFleet({super.key,required this.store});final FleetStore store;@override Widget build(BuildContext context)=>AnimatedBuilder(animation:store,builder:(context,_)=>MaterialApp(title:'BodaFleet',debugShowCheckedModeBanner:false,theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFFF5A623),brightness:store.theme=='light'?Brightness.light:Brightness.dark),scaffoldBackgroundColor:store.theme=='light'?const Color(0xFFEAF0F3):const Color(0xFF0B1017)),home:Home(store:store)));}
