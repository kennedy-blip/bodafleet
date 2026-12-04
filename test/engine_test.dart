import 'package:flutter_test/flutter_test.dart';
import 'package:bodafleet/models/models.dart';
import 'package:bodafleet/mobility/engine.dart';
void main(){test('shift estimate computes gap, net and payoff days',(){final r=MobilityEngine.estimate(700,500,150,14000);expect(r.shortfall,200);expect(r.net,350);expect(r.days,20);});test('maintenance countdown identifies overdue oil',(){final b=Bike(id:'1',plate:'KXX 001A',rider:'R',phone:'0700',stage:'Town',bay:'A1',odo:2200,loan:1000,target:500);expect(MobilityEngine.services(b).first.state,'Overdue');});}
