"use strict";
const portalAssets = {"index.wasm":[[["pm210-web2-wasm-1.bin",7340032,"04aecf48154142f55cf036c700cdf517a253a6283b139b634d1deeedc40a32c9"],["pm210-web2-wasm-2.bin",2774259,"c445fae24793295f69bc9c130c5c35ef1df200e4ad766b77f3a22e423a72e6b6"]],39514754,"application/wasm"],"pm-world-shared.pck":[[["pm-world-shared-69f0895951182782.bin",2050798,"69f0895951182782f49fd08ceb010ac2665bb1d6f2572c93021254e643a69e3f"]],2453212,"application/octet-stream"],"pm-world-1.pck":[[["pm25-lumoria-8ffbccabe6ca17ff.bin",1724114,"8ffbccabe6ca17ffd67d5974d160c90f8feb8956d4cdfc722b3e0790427b1039"]],3462784,"application/octet-stream"],"pm-world-2.pck":[[["pm26-cubarium-0efbc0eea65c4f06.bin",502783,"0efbc0eea65c4f06685205d31aade8367b941bb32f18980440432837aa78e879"]],818112,"application/octet-stream"],"pm-world-3.pck":[[["pm27-chronos-0d973488a2ffde85.bin",838815,"0d973488a2ffde85ba16f423bff4292a8eddb6c9f74879eecec45291ddf4127e"]],1151408,"application/octet-stream"],"pm-world-5.pck":[[["pm-world-5-9b96316322be5ad5.bin",29281,"9b96316322be5ad5b8a5913fdecab6f87b8c9deeaa1850167ce3df3ca4a91c12"]],30048,"application/octet-stream"],"pm-world-6.pck":[[["pm-world-6-b182358fb91a2f9e.bin",28403,"b182358fb91a2f9eea88de853cc54027fdca8f7dc16fdb14e8c29da44807a39f"]],29216,"application/octet-stream"],"pm-world-7.pck":[[["pm-world-7-324555348a4e0777.bin",37169,"324555348a4e0777073e516230073a2b2e45094df47ad65f1e484badab570849"]],37328,"application/octet-stream"],"pm-world-8.pck":[[["pm-world-8-6f132b878e4cc631.bin",61220,"6f132b878e4cc6313b3f42af2edfa45c5444ff128484feb335e84150d92f5baf"]],62464,"application/octet-stream"],"pm-world-9.pck":[[["pm-world-9-2665ed7b641b028c.bin",74311,"2665ed7b641b028c080a5be5e8d61eabc5b2a72c59c42fc8d5062dc6f6a18629"]],75520,"application/octet-stream"],"pm-world-10.pck":[[["pm-world-10-8ddc53cab687dc1c.bin",72453,"8ddc53cab687dc1cad8a9f3d65711b3ce70d5829627172edf73064ae014cae8a"]],72688,"application/octet-stream"],"pm-world-11.pck":[[["pm-world-11-0578a7a5536c221a.bin",65748,"0578a7a5536c221aede185ad7c57a1c0bff259d3165e141b45430d5cdf2b0c07"]],67376,"application/octet-stream"],"both-app":[[["pm-both-app-39f2b9bbf411b38c.bin",701057,"39f2b9bbf411b38cae1afeb3caaa38b0fa975586ce4bea04692e16641e75745c"]],1372416,"application/octet-stream"],"common":[[["pm-common-6857982f68d9e6b1.bin",2406800,"6857982f68d9e6b1ed40788a99ebefd76b093a4e1a4a7846cdbff1bdd89bcdd6"]],2589264,"application/octet-stream"],"s3tc":[[["pm-s3tc-75a8c076ae530ecf.bin",4981094,"75a8c076ae530ecff6c27471188b52da97902addb2dcdb01a71d0c841749af8b"]],8215088,"application/octet-stream"],"etc2":[[["pm-etc2-515a631388bf8a47.bin",4532396,"515a631388bf8a4789656ab2785a497388ef9501eb79efae8a7f92681aeb2f0f"]],8215088,"application/octet-stream"],"both-index":[[["pm-both-index-46f8c7295f203aa5.bin",15251,"46f8c7295f203aa5753ed6a65cfeca9fdeae24c62acb9cc65ab0f6ea081bb04c"]],33952,"application/octet-stream"],"s3tc-app":[[["pm-s3tc-app-2b72dd84bdcee17b.bin",700900,"2b72dd84bdcee17b366baf4c6a495b18745e5452c60f3be04ce290ad873a4260"]],1370480,"application/octet-stream"],"s3tc-index":[[["pm-s3tc-index-68b5cff7cfb5f07d.bin",14721,"68b5cff7cfb5f07d564f5b0ea3a0b84f8a8258229f8aff51c7d1d06352f6afac"]],31760,"application/octet-stream"],"etc2-app":[[["pm-etc2-app-43aa1ccef764fdc3.bin",700900,"43aa1ccef764fdc33fc296e9d2bbccee4bdecc936756cd259a0fa3bc33ba2e05"]],1370480,"application/octet-stream"],"etc2-index":[[["pm-etc2-index-2b76a06d3f4473bf.bin",14723,"2b76a06d3f4473bfe5065f4ca761d169e6ecd22f1e8edddf38743eae424e3942"]],31760,"application/octet-stream"],"recon-world-5":[[["pm-recon-world-5-73ceeb6ff0e28471.bin",14033,"73ceeb6ff0e2847161d00a78ed62a8a015c005f005cea1d96ca0fbb809d088ab"]],36192,"application/octet-stream"],"recon-world-6":[[["pm-recon-world-6-0d79ba4999adcc64.bin",17810,"0d79ba4999adcc64497a6f422bac98d87e5bf8de23042041a7a03e5b070bee11"]],48256,"application/octet-stream"],"recon-world-7":[[["pm-recon-world-7-e726d75af88dc04b.bin",12844,"e726d75af88dc04befb7709141e9e054a982bc866d25af758e55d2202a438ff0"]],31616,"application/octet-stream"],"recon-world-8":[[["pm-recon-world-8-f3b882542550587e.bin",11083,"f3b882542550587e673dff20cb289f9a446653100078b15ce4a1c47acc2a3175"]],28960,"application/octet-stream"],"recon-world-9":[[["pm-recon-world-9-da72663c4b15cf5d.bin",13952,"da72663c4b15cf5d3a4783b8b494004ebb731b338c50e387de102566cc2873c4"]],35200,"application/octet-stream"],"recon-world-10":[[["pm-recon-world-10-a40e34d0c59a19fa.bin",12197,"a40e34d0c59a19fa93e9b65a759ed0e947222455fc65e866e2b09b36d2a849e4"]],30096,"application/octet-stream"],"recon-world-11":[[["pm-recon-world-11-13cd8f9f2437958f.bin",15999,"13cd8f9f2437958fcc78063e1fb6963b8c6a5f94d2b2c14cb47f2b5d3067228c"]],40448,"application/octet-stream"],"alc28-app-both":[[["pm28-both-app-5af8b5293a33fa65.bin",839342,"5af8b5293a33fa65081ea6804eb01cd96e85e6153bb669fe2194d38fada2a0c8"]],1822768,"application/octet-stream"],"alc28-index-both":[[["pm28-both-idx-71a004293a8b9424.bin",15306,"71a004293a8b94246c221b41a19b11e0197a3977eef765499025cc945c544d7c"]],34016,"application/octet-stream"],"alc28-app-s3tc":[[["pm28-s3tc-app-3d0671ee4eca2b2d.bin",839171,"3d0671ee4eca2b2da3a7b9152f41a41b77df1d8878d6ada07dd0c9b4cf5dd4f8"]],1820832,"application/octet-stream"],"alc28-index-s3tc":[[["pm28-s3tc-idx-13ac635d53168e28.bin",14787,"13ac635d53168e28ea988ddb93c84e815bf54be6d0eef1748ec007b1c925b310"]],31824,"application/octet-stream"],"alc28-app-etc2":[[["pm28-etc2-app-f98000f7fa1c17c2.bin",839171,"f98000f7fa1c17c242a0df94d511a3adad480d5ba20434ed1506f11c70168513"]],1820832,"application/octet-stream"],"alc28-index-etc2":[[["pm28-etc2-idx-2a3fe413c94ec4ba.bin",14790,"2a3fe413c94ec4ba590e429fba1fb4cd7327ef306ea6491ed1c59e83843fce5e"]],31824,"application/octet-stream"],"alchemy-lumoria-28":[[["pm28-alchemy-e728934a0639f676.bin",700411,"e728934a0639f676fd185f89599c2886ca66cecc12a185dedfa83f348d296b40"]],876080,"application/octet-stream"],"frozen-world-29":[[["pm29-frozen-774d5ab558da7329.bin",550000,"774d5ab558da732947a930ad9e76a3f3da3010ef0c0375335b277baeeec2d4f7"],["pm29-frozen-9ad1f5be6809b1e2.bin",550000,"9ad1f5be6809b1e2e2a22303e66a4140a1bb6a40f9ba6d9b40cab90b6ac4aeab"],["pm29-frozen-9e707fc951805ec6.bin",550000,"9e707fc951805ec6e444c02537858b41621f9d2c3114f3b1d3a37beed4b9de34"],["pm29-frozen-8c05571835882780.bin",550000,"8c0557183588278029d82a958565e3bfcff30f29d71ea73da588bd284ac800ca"],["pm29-frozen-60f3e5451ae3e7f0.bin",550000,"60f3e5451ae3e7f0421d3c1a279f27899cdd6d62bea225bf13ca18892c8b060d"],["pm29-frozen-463ba3cdf286c890.bin",550000,"463ba3cdf286c890fe7aec209f43886329ca361f320e491109f9e8df895ae8f0"],["pm29-frozen-8bc51a155ec41091.bin",550000,"8bc51a155ec41091368c64b7132dc06c86952ee474f235544eee2b05f65f0928"],["pm29-frozen-90ae623213508a06.bin",550000,"90ae623213508a067198f994b9fdcb5fdabf9b60bff2e30d55b20e44a3a859e1"],["pm29-frozen-8826c84d89d9a351.bin",550000,"8826c84d89d9a35196a4e3c4824afe107f83fed232c67ed5c8340c7a84bae71e"],["pm29-frozen-b50eda0660b43fb6.bin",550000,"b50eda0660b43fb632f45ef0c16b1e7ae12f5c190c592830ebfc70026946dd8c"],["pm29-frozen-a1ad1bd0303a1493.bin",550000,"a1ad1bd0303a1493b6e7e2f1772ef5afb0a5de81c54127a3dd53d9981ae7a575"],["pm29-frozen-26b54fc620b9d5ed.bin",550000,"26b54fc620b9d5edc280e8c9f20ecdce54c74960e08c9319931eaad87a19ecae"],["pm29-frozen-d817095c625b36b5.bin",550000,"d817095c625b36b5735af25147601f3d99b0e0c3f5cd6b6d054b2a72c8d194ed"],["pm29-frozen-741ff23a4e521ced.bin",365309,"741ff23a4e521cedf6f576dffd7df8659739259c177c775fdda64e88fe35fb7c"]],8012464,"application/octet-stream"],"frozen29-patch-both":[[["pm29-both-patch-d304dedc4948ab4c.bin",38684,"d304dedc4948ab4c916c463d3783e2925e278d8dc462e8147666b8aa2fe6c017"]],110896,"application/octet-stream"],"frozen29-patch-s3tc":[[["pm29-s3tc-patch-7a99e3adf0ba1d82.bin",38102,"7a99e3adf0ba1d82e3b402631262e22e2683afc350991b12683890f09ce74dcd"]],108704,"application/octet-stream"],"frozen29-patch-etc2":[[["pm29-etc2-patch-bdb4d236a04b1aec.bin",38103,"bdb4d236a04b1aec46ea61169916fd0d750ef412ed3e4a9c5df1084e48398898"]],108704,"application/octet-stream"],"copper-world-210":[[["pm210-copper-d9b35ab698325bfa.bin",550000,"d9b35ab698325bfa043fe1a6bdff5637dcb69aa7b9440cf706b7bd159e2fcfc4"],["pm210-copper-6bc7144aab56ca14.bin",550000,"6bc7144aab56ca14458a1ec24c74c02e73f2e0b2a5c4756cdb99537f80f99535"],["pm210-copper-d99feb03cdc545e0.bin",550000,"d99feb03cdc545e081494f27c58088ac160b8221a51ab35b39c527a8fed90992"],["pm210-copper-251c074373c1a390.bin",550000,"251c074373c1a390521804afbddbe643acce8d15ce6f7fa0264713ff4cf129fa"],["pm210-copper-f8547a45f32ca5fc.bin",550000,"f8547a45f32ca5fcad21f0882421deaafea5f0e27bebcd2d93d3bce2f45ab38f"],["pm210-copper-3102b570b1b1f108.bin",550000,"3102b570b1b1f108804170fc5e2a28463a0b2768d165866b6b13f96d929fcdbb"],["pm210-copper-1350bc0486897e9d.bin",550000,"1350bc0486897e9dd83d18a6c3ff7cd1acfe8e51efd1936df23107555bec3684"],["pm210-copper-938115d1d54ca114.bin",550000,"938115d1d54ca1149d3cd61f9eec833c2e63805ede07ef78455ab4c7fe58dcf8"],["pm210-copper-fc5d47a111e8f7e9.bin",550000,"fc5d47a111e8f7e97898fc6378fd8d1fa3d40dc175a88a3ab7ac6113410c813b"],["pm210-copper-0dff6a24af7e0f7e.bin",550000,"0dff6a24af7e0f7e4c05c6f7b3226921dbb8e9a7569d830e895b6b308cfd1fd3"],["pm210-copper-2de3c519922f680e.bin",550000,"2de3c519922f680e71e4b47d7740931802cea2acf27c0deaba34e52889c7dbe6"],["pm210-copper-50a93211859cb866.bin",550000,"50a93211859cb866bc26eaa15942989555c2868438d0e2bc28f7b087fb9fc99d"],["pm210-copper-f3179d669dc72c9b.bin",550000,"f3179d669dc72c9b728b250710d4cfe5d69ce632e041e0105d21f0adce902362"],["pm210-copper-cc56c488a131f1b2.bin",550000,"cc56c488a131f1b2126c0da4bb673189738f1cc3fd33ad2faeefa2eddbbdf823"],["pm210-copper-0c5c02caf9b181e4.bin",380039,"0c5c02caf9b181e4fe6e544cb7413d09c4a432956fd7d05b6639a785fe798de8"]],8626928,"application/octet-stream"],"copper210-patch-both":[[["pm210-both-patch-07a2685472cb61cb.bin",57429,"07a2685472cb61cb30fca482e69f31e79ffc8f3e79eb118978fd2288badf84d6"]],200976,"application/octet-stream"],"copper210-patch-s3tc":[[["pm210-s3tc-patch-ed36552cb6f4cc44.bin",56907,"ed36552cb6f4cc447538266310489365a125f8b4df10f353aa8eb45843a85501"]],198784,"application/octet-stream"],"copper210-patch-etc2":[[["pm210-etc2-patch-45a56ff08525739c.bin",56900,"45a56ff08525739c8a9eb093c2868b5f3b54a14d585c4f0b09a1d8bdf72f6762"]],198784,"application/octet-stream"],"sunken-world-211":[[["pm211-sunken-81fe4e07e98aba75.bin",550000,"81fe4e07e98aba75479d217c754f90f166eab3c4e286b6928da3caed43ed82f7"],["pm211-sunken-db1d01a85b650bca.bin",550000,"db1d01a85b650bcafc7fe9826eb56b9885ac25209c6130d788ed8244cfa48126"],["pm211-sunken-02a3491219dc7701.bin",550000,"02a3491219dc77014ae12ce2157c148c74932c123826facd3ba97bbcd7b498ea"],["pm211-sunken-9265bb5d5594f227.bin",550000,"9265bb5d5594f227adfe963a04211d0a559781663a4e2b53e941bc4c6dfe9681"],["pm211-sunken-2dab63cdacaa935c.bin",550000,"2dab63cdacaa935caa0c8d66b7f0c7ab78c818bf2658b69b53deffd3562f1556"],["pm211-sunken-b1387f63a895f068.bin",550000,"b1387f63a895f068737cb2dfd02df7a268dad7979526a30f754fda4564da6b42"],["pm211-sunken-90af08e505a3f14b.bin",550000,"90af08e505a3f14b88b16ddd264f3917d619161c671350aaee053cafdb48c3c3"],["pm211-sunken-87d81e3612aed228.bin",550000,"87d81e3612aed2287cd8a1e80a755f93990fcd285ccbaff7ab1d4e14e567a5de"],["pm211-sunken-2e9b79af2f06e794.bin",550000,"2e9b79af2f06e7943429afc5862c35a8a4bc5bcd600848ef0edb0729abd5626f"],["pm211-sunken-78682f745dad1dd3.bin",550000,"78682f745dad1dd3b833f4d0d391724f64486127aeec230183da82b233c79841"],["pm211-sunken-c6c0f4773f4942b4.bin",550000,"c6c0f4773f4942b48471fe08698a0b065ea7731e1a25a33b1c753754702143ca"],["pm211-sunken-adcb622153fbb5dd.bin",550000,"adcb622153fbb5ddaff644c3f8e830145be239f614bd5b4d2414564fb0936c1e"],["pm211-sunken-a6f00f6afdb90e23.bin",550000,"a6f00f6afdb90e231814c72c6c33c96fe1d790ebb9e0c3f81082bdf645161662"],["pm211-sunken-93840c79b7f73dbc.bin",550000,"93840c79b7f73dbc9cb7710a90508eae40022544bfaabc9a7bc39cc868def741"],["pm211-sunken-6a1f54cc869d39e5.bin",550000,"6a1f54cc869d39e5056d48f3a59493c233b630ab495be96c79f281632d1e7ec4"],["pm211-sunken-fb904df473f5ed4f.bin",550000,"fb904df473f5ed4f6808e542129032205971ffa93972c8174545096563f937eb"],["pm211-sunken-d33ade277b114887.bin",550000,"d33ade277b114887bd809ba4b86328557cce9ea279403ba877db3e66219c0c19"],["pm211-sunken-335d0d02bfeb4fd9.bin",550000,"335d0d02bfeb4fd9cd6daf30392e11381a260057634d4e2791f2b945e11993cd"],["pm211-sunken-a540dea7c02914dc.bin",550000,"a540dea7c02914dc8b006512fe615079623cd285e6c1551e094524cbd5395032"],["pm211-sunken-94f51bf0a8219d3e.bin",469390,"94f51bf0a8219d3e060215ee4e811013bfa10371c5833f42a1e4f187ff54e9dd"]],11661856,"application/octet-stream"],"sunken211-patch-both":[[["pm211-both-patch-2719e252a6ef5918.bin",65638,"2719e252a6ef59186bef1d23d6b68884d864794e78c7e93d4ae03e1548b59b4b"]],230304,"application/octet-stream"],"sunken211-patch-s3tc":[[["pm211-s3tc-patch-3566b2eb28712223.bin",65050,"3566b2eb287122239748540cea6ef942abbe8d11ef4f1e98ae8edd24b23690a3"]],228112,"application/octet-stream"],"sunken211-patch-etc2":[[["pm211-etc2-patch-327607d471bd3f0e.bin",65050,"327607d471bd3f0e58bace4957983be3d8198c50fb27daf771d939073947bd77"]],228112,"application/octet-stream"],"storm-world-212":[[["pm212-storm-b08cb5421b300253.bin",550000,"b08cb5421b30025343f43a4e2e09c8e735cd9ebb4c0cfa34910d2268762592ff"],["pm212-storm-406eedcb62b26707.bin",550000,"406eedcb62b26707fcda4cea7af170ea6ef892b4399a3e925ed4eb6466389443"],["pm212-storm-31614346931c5a1e.bin",550000,"31614346931c5a1e03b25fc4e2057ade83e99fb5697cd4dbe37df38921b44661"],["pm212-storm-d0e465c0b9b16230.bin",550000,"d0e465c0b9b16230ad30e4916055641a81a569386d4272254ed6f49a10b49922"],["pm212-storm-654e235846ed65e1.bin",550000,"654e235846ed65e1dc8f5db8d3f9af24bbcaf3fac51069e89e0e6d3b8897c194"],["pm212-storm-8cd17b35934fdefc.bin",550000,"8cd17b35934fdefc23472cd8b40731c06c305e0f4091769286d25f9de37094d7"],["pm212-storm-0318b22b3d3a70f7.bin",550000,"0318b22b3d3a70f7bc245afe15e1ee06f87e7c606e2d243b3237e0660cc228ed"],["pm212-storm-586a310d61224076.bin",550000,"586a310d612240766814aaa2f63065c6022c0eb50aebcc536056842291e5bf8b"],["pm212-storm-8a786cf2871d63f3.bin",550000,"8a786cf2871d63f3997b1c7c09b54052b1f361e40be17a9194eb8919d5a88080"],["pm212-storm-af140c01e5baa627.bin",550000,"af140c01e5baa627a8bd02b54f8aa68d68520ac0272bb5b69c43eda6378ea612"],["pm212-storm-f2fbfeec707b2a9b.bin",550000,"f2fbfeec707b2a9b1d167f081be22cb6d3aec5035af6b11d7306c235717ec93f"],["pm212-storm-9c730bc662118f5b.bin",550000,"9c730bc662118f5bcc1c7cbb0fb805a4a4e2a93910abb1bf86cb3bd8d7cad75d"],["pm212-storm-fc83e6f52d4d48f1.bin",550000,"fc83e6f52d4d48f13f6811248938cf7b27c391537182718a76619705df2d392c"],["pm212-storm-f27289745836347f.bin",550000,"f27289745836347fe84797604fe2bdf3560dda4a0b5bf5c7b6ef641338e8f28e"],["pm212-storm-9f5f6b666897f8aa.bin",550000,"9f5f6b666897f8aab2fc9ce029aa026cba3b6f6d8e1c609c9c62840ed2a92c48"],["pm212-storm-e5e07041ce8f3dca.bin",550000,"e5e07041ce8f3dca6370ac3e8b90e810e84432e50181997dd285f156bc810b96"],["pm212-storm-23963daeb83edd35.bin",466760,"23963daeb83edd3571723b13b2067ea1530c3a2fb15d0a45d353c4fd72592c27"]],9791040,"application/octet-stream"],"storm212-patch-both":[[["pm212-both-patch-bc942babaf5c82c4.bin",86789,"bc942babaf5c82c47701909430d5d819e6511b44ebc1ef594f0c1b42756d1632"]],300192,"application/octet-stream"],"storm212-patch-s3tc":[[["pm212-s3tc-patch-f392ddfa10c00df0.bin",86281,"f392ddfa10c00df0736ffa32c77326e15bf40f07e19503b2e1d8cff1aea568fa"]],298000,"application/octet-stream"],"storm212-patch-etc2":[[["pm212-etc2-patch-5df15db4dcbb3a6b.bin",86282,"5df15db4dcbb3a6b6a7e0872796d3acc949efbb6d95b7baaac479648f500d926"]],298000,"application/octet-stream"],"amber-world-213":[[["pm213-amber-8f355a70fc93c040.bin",550000,"8f355a70fc93c0402a6aa3d24a3302194004285c7cc5c5df07c2583d1f349830"],["pm213-amber-492fe32aa4fa56d1.bin",550000,"492fe32aa4fa56d128a46bf0476100219a7780e72b237e05170b4f9efb32d039"],["pm213-amber-fda2065ad1c33a87.bin",550000,"fda2065ad1c33a87e4d6482eea58cb07036588595794b14e8171d9d1b6bc92b9"],["pm213-amber-5f0713636b1e8f1f.bin",550000,"5f0713636b1e8f1f502e1ff5daab2eb53515f57ff61fe184bd4c16eb56696a77"],["pm213-amber-71788b23b2356bce.bin",550000,"71788b23b2356bcee93fae9bd2f100cc986c9e3818ad09c15e630257077b8870"],["pm213-amber-8fc9f6894e449c9c.bin",550000,"8fc9f6894e449c9cf8b4777cc11aaae83f1cdf85b3dbcf65ae2c8f653472a1e5"],["pm213-amber-7ba7adfa1f15ca3e.bin",550000,"7ba7adfa1f15ca3e0467e7ebd81da70b5627d083bdd8403f52826d0661a45d2f"],["pm213-amber-12809ccf604bd75b.bin",550000,"12809ccf604bd75b8db115cfcf788bd429bd90f29b4bce511b39681ce7096ca8"],["pm213-amber-535511548ccf97ac.bin",550000,"535511548ccf97acf54fe47e9bc139cc4c1b8c4b52ef25569deb7ae62e7e0041"],["pm213-amber-a4af1dfcb074158a.bin",550000,"a4af1dfcb074158a45e45c2b4dd209ce5a6ec4ea9a0867698541a857e4c05082"],["pm213-amber-1e9335047d151123.bin",550000,"1e9335047d1511230ec8f47261b4ca6f3cee7bae1a04de7daa21e21d82c5e2d7"],["pm213-amber-0d62630bf598ed64.bin",550000,"0d62630bf598ed64359cc22128ce609530b7d65f7f56712109d3439df924e512"],["pm213-amber-5b5bcb63e7cff15e.bin",550000,"5b5bcb63e7cff15e32c9043989bd4fbd8c86f4a3ce2cc0b9ccad84282910127a"],["pm213-amber-87487d88d73a40aa.bin",550000,"87487d88d73a40aa67ac3b6a70f8ae31bf286e11cde3b64b7b53a70ead2456ad"],["pm213-amber-c33d9fa60ce04fd5.bin",550000,"c33d9fa60ce04fd5585c77948ef4f6bc6e7dc45af785089842044dcbfead2f4d"],["pm213-amber-17b8fae78d102b03.bin",550000,"17b8fae78d102b0337c18894a3536c1e92b040b59c7ca57e5882215411488757"],["pm213-amber-3ec5b2c821446ed2.bin",550000,"3ec5b2c821446ed26579bda89525c8b7a585df6121293d9696bf6d04443261ce"],["pm213-amber-c69282fa58320c1f.bin",550000,"c69282fa58320c1f716147630c02bf524622c0574fc99cabb0df80f4be006b12"],["pm213-amber-18973f8330444087.bin",400352,"18973f833044408744958b833e3f6b04b9d6b3035fb472b5b6cf53597b3d9fb5"]],10818432,"application/octet-stream"],"amber213-patch-both":[[["pm213-both-patch-f832f4513791562a.bin",86781,"f832f4513791562a8f95dda4d9b80faa3bdc0b30bbcabd03010cb80c511cffe3"]],300976,"application/octet-stream"],"amber213-patch-s3tc":[[["pm213-s3tc-patch-436790b78d580bce.bin",86269,"436790b78d580bced8f08270abf17eb8340c90732972a16bb7e196b64f6f7458"]],298784,"application/octet-stream"],"amber213-patch-etc2":[[["pm213-etc2-patch-e7a2d4270c87ae38.bin",86274,"e7a2d4270c87ae389dc1a09550875929e602489811b368086f4bec797367c4a5"]],298784,"application/octet-stream"]};
const portalPacks = {"both":{"files":["alc28-app-both","common","s3tc","etc2","alc28-index-both","frozen29-patch-both","copper210-patch-both","sunken211-patch-both","storm212-patch-both","amber213-patch-both"],"size":22019568,"directory":21985776},"s3tc":{"files":["alc28-app-s3tc","common","s3tc","alc28-index-s3tc","frozen29-patch-s3tc","copper210-patch-s3tc","sunken211-patch-s3tc","storm212-patch-s3tc","amber213-patch-s3tc"],"size":13789392,"directory":13757792},"etc2":{"files":["alc28-app-etc2","common","etc2","alc28-index-etc2","frozen29-patch-etc2","copper210-patch-etc2","sunken211-patch-etc2","storm212-patch-etc2","amber213-patch-etc2"],"size":13789392,"directory":13757792}};
const portalRecon = {"5":{"file":"frozen-world-29","directory":8038896},"6":{"file":"copper-world-210","directory":8652944},"7":{"file":"sunken-world-211","directory":11695152},"8":{"file":"storm-world-212","directory":9848784},"9":{"file":"amber-world-213","directory":10889072},"10":{"file":"recon-world-10","directory":102496},"11":{"file":"recon-world-11","directory":107536},"1":{"file":"alchemy-lumoria-28","directory":4335696}};
// The generated manifest above is immutable. A version on the page URL must not
// bust unchanged chunks. Nothing here opens or evicts the player's /userfs DB.
const portalLoading = window.portalLoading = (() => {
  const baseURL = new URL(".", document.currentScript.src);
  const transfers = new Map();
  const startup = new Map();
  const observers = new Set();
  const activeDownloads = new Set();
  let selected = portalPacks.both;
  let errorText = null;
  let scheduled = 0;
  let started = false;

  function selectGraphics(gl) {
    if (started || !portalPacks.s3tc || !portalPacks.etc2) return;
    try {
      // The desktop normal maps require RGTC in addition to S3TC. If a probe
      // is inconclusive, retain both original Godot remaps and let it decide.
      if (gl.getExtension("WEBGL_compressed_texture_s3tc") &&
          gl.getExtension("EXT_texture_compression_rgtc")) {
        selected = portalPacks.s3tc;
      } else if (gl.getExtension("WEBGL_compressed_texture_etc")) {
        selected = portalPacks.etc2;
      }
    } catch (_) { selected = portalPacks.both; }
  }

  function begin() {
    if (started) return;
    started = true;
    for (const file of ["index.wasm", ...selected.files]) {
      for (const [,size,hash] of portalAssets[file][0]) {
        startup.set(hash, {size, loaded:0, verified:false, cache:false, retrying:false});
      }
    }
  }
  function snapshot() {
    const report = {loaded:0, total:0, verified:0, fromCache:0, retrying:0};
    for (const part of startup.values()) {
      report.total += part.size;
      report.loaded += part.loaded;
      if (part.verified) report.verified += part.size;
      if (part.cache) report.fromCache += part.size;
      if (part.retrying) report.retrying++;
    }
    return report;
  }
  function changed() {
    if (!observers.size || scheduled) return;
    scheduled = requestAnimationFrame(() => {
      scheduled = 0;
      const report = snapshot();
      for (const fn of observers) fn(report);
    });
  }
  function watch(fn) {
    begin();
    observers.add(fn);
    fn(snapshot());
    return () => observers.delete(fn);
  }

  // Bounded waits are important on mobile Safari, including blocked/private
  // storage. Never wait for cache writes before letting WebAssembly run.
  let cache;
  function openCache() {
    // Arm the fallback only at first use, after WebGL probing. Otherwise a
    // blocked main thread could discard a healthy cache before its first read.
    if (!cache) cache = new Promise(resolve => {
      let request;
      try { request = indexedDB.open("portal-market-asset-cache", 1); }
      catch (_) { resolve(null); return; }
      let finished = false;
      function end(db) {
        if (finished) { if (db) db.close(); return; }
        finished = true;
        clearTimeout(timer);
        resolve(db);
      }
      const timer = setTimeout(() => end(null), 1800);
      request.onupgradeneeded = () => {
        request.result.createObjectStore("chunks").createIndex("stored", "stored");
      };
      request.onsuccess = () => {
        const db = request.result;
        db.onversionchange = () => db.close();
        end(db);
      };
      request.onerror = request.onblocked = () => end(null);
    });
    return cache;
  }
  function read(db, key) {
    return new Promise(resolve => {
      const timer = setTimeout(() => resolve(null), 2800);
      function end(bytes) { clearTimeout(timer); resolve(bytes); }
      try {
        const get = db.transaction("chunks").objectStore("chunks").get(key);
        get.onsuccess = () => end(get.result?.bytes);
        get.onerror = () => end(null);
      } catch (_) { end(null); }
    });
  }
  function write(db, key, bytes) {
    try {
      const tx = db.transaction("chunks", "readwrite");
      tx.onerror = event => event.preventDefault();
      const store = tx.objectStore("chunks");
      const put = store.put({bytes, stored:Date.now()}, key);
      put.onsuccess = () => {
        const count = store.count();
        count.onsuccess = () => {
          let excess = count.result - 30;
          if (excess <= 0) return;
          const previous = store.index("stored").openKeyCursor();
          previous.onsuccess = () => {
            const item = previous.result;
            if (!item || excess <= 0) return;
            if (!startup.has(item.primaryKey) && item.primaryKey !== key) {
              store.delete(item.primaryKey);
              excess--;
            }
            item.continue();
          };
        };
      };
    } catch (_) { /* Optional, including when storage is disabled. */ }
  }

  async function valid(bytes, size, hash) {
    if (!(bytes instanceof ArrayBuffer) || bytes.byteLength !== size) return false;
    const sum = await crypto.subtle.digest("SHA-256", bytes);
    return Array.from(new Uint8Array(sum), n => n.toString(16).padStart(2, "0")).join("") === hash;
  }
  function badData(name) {
    const error = new Error("Invalid game file: " + name);
    error.corrupt = true;
    return error;
  }
  async function download([name,size,hash], item, attempt) {
    const stop = new AbortController();
    if (item) activeDownloads.add(stop);
    // Only interrupt a stalled reader. A big transfer on a slow connection can
    // legitimately last much longer than 18 seconds when data is still flowing.
    let last = performance.now();
    const watchdog = setInterval(() => {
      if (performance.now() - last >= 18000) stop.abort();
    }, 2000);
    const deadline = setTimeout(() => stop.abort(), 150000);
    try {
      const response = await fetch(new URL(name, baseURL), {
        signal:stop.signal, cache:attempt ? "reload" : "default"
      });
      if (!response.ok || !response.body) {
        if (response.body) void response.body.cancel().catch(() => {});
        throw new Error("HTTP " + response.status + " for " + name);
      }
      const bytes = new Uint8Array(size);
      const reader = response.body.getReader();
      let offset = 0;
      try {
        for (;;) {
          const {value,done} = await reader.read();
          if (done) break;
          last = performance.now();
          if (offset + value.byteLength > size) throw badData(name);
          bytes.set(value, offset);
          offset += value.byteLength;
          if (item && offset > item.loaded) {
            // Account at most once for bytes that arrive again on a retry.
            item.loaded = Math.min(offset, size - 1);
            changed();
          }
        }
      } catch (error) {
        void reader.cancel().catch(() => {});
        throw error;
      } finally { reader.releaseLock(); }
      if (offset !== size || !await valid(bytes.buffer, size, hash)) throw badData(name);
      return bytes.buffer;
    } finally {
      clearInterval(watchdog);
      clearTimeout(deadline);
      if (item) activeDownloads.delete(stop);
    }
  }
  function fail(error) {
    if (errorText) return;
    errorText = navigator.onLine === false ? "Нет подключения к сети. Проверь интернет и повтори загрузку."
      : error.corrupt ? "Файл игры загрузился с ошибкой. Попробуй загрузить его ещё раз."
      : error.name === "AbortError" ? "Сервер долго не отвечает. Проверь соединение и повтори загрузку."
      : "Не удалось получить файлы игры. Проверь соединение и попробуй снова.";
    for (const request of activeDownloads) request.abort();
  }
  async function getPart(part) {
    const [,size,key] = part;
    const item = startup.get(key);
    const db = await openCache();
    const local = db && await read(db, key);
    let bytes = null;
    if (local && await valid(local, size, key)) {
      bytes = local;
      if (item) item.cache = true;
    } else {
      for (let attempt = 0; attempt < 2; attempt++) {
        if (item && errorText) throw new Error(errorText);
        try {
          bytes = await download(part, item, attempt);
          break;
        } catch (error) {
          if (attempt || (item && errorText) || navigator.onLine === false) {
            if (item) fail(error);
            throw error;
          }
          if (item) { item.retrying = true; changed(); }
          await new Promise(resolve => setTimeout(resolve, 450));
        }
      }
      if (db) write(db, key, bytes);
    }
    if (item) {
      item.loaded = size;
      item.verified = true;
      item.retrying = false;
      changed();
    }
    return bytes;
  }
  function partRequest(part) {
    const key = part[2];
    if (!transfers.has(key)) {
      transfers.set(key, getPart(part).finally(() => transfers.delete(key)));
    }
    return transfers.get(key);
  }

  function unpack(name) {
    const [parts,size,mime] = portalAssets[name];
    // Start independent transfers now, but feed each gzip stream in order.
    // The rejection handler is attached even for a not-yet-consumed chunk.
    const loadPart = part => partRequest(part).then(bytes => ({bytes}), error => ({error}));
    const queued = [];
    if (name === 'storm-world-212' || name === 'amber-world-213') {
      for (let i=0; i<parts.length; ++i) {
        queued.push(i < 4 ? loadPart(parts[i]) :
          queued[i-4].then(result => result.error ? result : loadPart(parts[i])));
      }
    } else for (const part of parts) queued.push(loadPart(part));
    const compressed = new ReadableStream({
      async pull(controller) {
        if (!queued.length) { controller.close(); return; }
        const {bytes,error} = await queued.shift();
        if (error) controller.error(error);
        else controller.enqueue(new Uint8Array(bytes));
      },
      cancel() { queued.length = 0; }
    });
    return new Response(compressed.pipeThrough(new DecompressionStream("gzip")), {
      headers:{"Content-Type":mime,"Content-Length":String(size)}
    });
  }
  async function fill(name, target, offset) {
    const end = offset + portalAssets[name][1];
    const reader = unpack(name).body.getReader();
    try {
      for (;;) {
        const {done, value} = await reader.read();
        if (done) break;
        if (offset + value.byteLength > end) throw badData(name);
        target.set(value, offset);
        offset += value.byteLength;
      }
      if (offset !== end) throw badData(name);
    } catch (error) {
      void reader.cancel().catch(() => {});
      throw error;
    } finally { reader.releaseLock(); }
  }
  async function assemble(files, size) {
    const buffer = new Uint8Array(size);
    let offset = 0;
    const jobs = files.map(file => {
      const start = offset;
      offset += portalAssets[file][1];
      return fill(file, buffer, start);
    });
    await Promise.all(jobs);
    if (offset !== size) throw badData("PCK");
    return buffer.buffer;
  }
  async function loadPack() {
    begin();
    try {
      const pack = await assemble(selected.files, selected.size);
      if (selected.directory) new DataView(pack).setUint32(32, selected.directory, true);
      performance.mark("pm:pack-ready");
      return pack;
    } catch (error) { fail(error); throw error; }
  }
  function assetFetch(file) {
    const name = new URL(file, location.href).pathname.split("/").pop();
    if (name === "index.wasm") begin();
    if (name === "index.pck") return loadPack().then(bytes => new Response(bytes));
    if (Object.hasOwn(portalAssets, name)) return Promise.resolve(unpack(name));
    return fetch(file);
  }

  const staged = new Map();
  function stage(key) {
    if (staged.has(key)) return staged.get(key);
    const file = "pm-world-" + key + ".pck";
    const files = [file];
    const reconstruction = portalRecon[key];
    if (reconstruction) files.push(reconstruction.file);
    const size = files.reduce((total,x) => total + portalAssets[x][1], 0);
    const job = assemble(files, size).then(buffer => {
      if (reconstruction) new DataView(buffer).setUint32(32, reconstruction.directory, true);
      // A single write to MEMFS, never /userfs. Keep only the resolved flag.
      engine.copyToFS("/" + file, buffer);
    }).catch(error => {
      staged.delete(key);
      throw error;
    });
    staged.set(key, job);
    return job;
  }
  window.portalWorlds = {
    request(world, callback) {
      if (![1,2,3,5,6,7,8,9,10,11].includes(world)) {
        queueMicrotask(() => callback(world, false));
        return;
      }
      const keys = world === 1 || world === 3 ? ["shared",world] : [world];
      Promise.all(keys.map(stage)).then(
        () => callback(world, true),
        error => { console.warn("Portal world load:", error.message); callback(world, false); }
      );
    }
  };
  return {
    selectGraphics, watch, loadPack, assetFetch,
    get packSize() { return selected.size; },
    get error() { return errorText; }
  };
})();
function portalAssetFetch(file) { return portalLoading.assetFetch(file); }
