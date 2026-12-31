import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Checks public GitHub releases. Android requires user confirmation to install.
class UpdateService {
  static Future<void> check(BuildContext context, {bool manual=false}) async {
    final client=HttpClient()..connectionTimeout=const Duration(seconds:10);
    try{
      final info=await PackageInfo.fromPlatform();
      final request=await client.getUrl(Uri.parse('https://api.github.com/repos/emmanuelcalistoh850/Self-impromptu/releases/latest'));
      request.headers.set('Accept','application/vnd.github+json');
      final response=await request.close().timeout(const Duration(seconds:15));
      if(response.statusCode==404){
        if(manual&&context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No published release available.')));
        return;
      }
      if(response.statusCode!=200)throw StateError('Update service unavailable');
      final data=jsonDecode(await utf8.decoder.bind(response).join().timeout(const Duration(seconds:15))) as Map<String,dynamic>;
      final tag=data['tag_name'] as String;
      final version=tag.replaceFirst(RegExp(r'^v'), '');
      int compare(String a,String b){
        List<int> parts(String v)=>v.split('+').first.split('.').map((s)=>int.tryParse(s)??0).toList();
        final x=parts(a),y=parts(b);
        for(var i=0;i<3;i++){
          final d=(i<x.length?x[i]:0)-(i<y.length?y[i]:0);
          if(d!=0)return d;
        }
        return 0;
      }
      if(compare(version,info.version)<=0){
        if(manual&&context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('You have the latest version.')));
        return;
      }
      final assets=(data['assets'] as List).cast<Map<String,dynamic>>();
      final apk=assets.where((a)=>(a['name'] as String).toLowerCase().endsWith('.apk')).toList();
      if(!context.mounted)return;
      final accept=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:Text('Update available: $tag'),
        content:const Text('Download the signed APK and install it over your current app. Your local data should remain if the signing key and application ID match.'),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Later')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Get update')),
        ],
      ));
      if(accept==true){
        final url=Uri.parse(apk.isNotEmpty?apk.first['browser_download_url'] as String:data['html_url'] as String);
        if(url.scheme!='https'||url.host!='github.com')throw StateError('Invalid release URL');
        if(!await launchUrl(url,mode:LaunchMode.externalApplication))throw StateError('Could not open release');
      }
    }catch(e){
      if(manual&&context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Update check failed: $e')));
    }finally{client.close(force:true);}
  }
}
