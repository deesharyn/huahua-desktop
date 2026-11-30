import AppKit
@main struct CoreTests {
 static func main() throws {
  var checks = 0
  func expect(_ value: @autoclosure ()->Bool,_ message:String) { precondition(value(),message); checks += 1 }
  expect(AnimationSpec.all.values.reduce(0){$0+$1.count} == 57,"有效帧数")
  var rate = ActivityEstimator()
  expect(!rate.sample(count:100,now:0),"首次为基线")
  expect(rate.sample(count:101,now:0.125),"检测输入")
  expect(rate.rate > 0 && rate.rate <= 20,"平滑频率")
  expect(!rate.sample(count:2,now:0.25),"计数重置")
  expect(rate.rate == 0,"重置不产生打字峰值")
  expect(!rate.sample(count:2000,now:10),"唤醒不把历史输入算作新活动")
  rate.reset(); expect(!rate.sample(count:1,now:11),"显式复位")
  var machine = PetStateMachine()
  machine.update(now:1,keyboard:true,idleSeconds:0,sync:true,sleepAfter:60)
  expect(machine.state == .typing,"输入进入打字")
  machine.interact(.jumping,now:1.1,duration:1); expect(machine.state == .typing,"打字优先")
  machine.update(now:2.49,keyboard:false,idleSeconds:1.49,sync:true,sleepAfter:60)
  expect(machine.state == .typing,"1.5 秒前继续打字")
  machine.update(now:2.5,keyboard:false,idleSeconds:1.5,sync:true,sleepAfter:60)
  expect(machine.state == .idle,"1.5 秒后待机")
  machine.update(now:61,keyboard:false,idleSeconds:60,sync:true,sleepAfter:60)
  expect(machine.state == .sleeping,"60 秒睡眠")
  machine.update(now:62,keyboard:false,idleSeconds:0,sync:true,sleepAfter:60)
  expect(machine.state == .idle,"鼠标唤醒")
  machine.update(now:130,keyboard:false,idleSeconds:61,sync:true,sleepAfter:60)
  machine.update(now:131,keyboard:true,idleSeconds:0,sync:true,sleepAfter:60)
  expect(machine.state == .typing,"睡眠直接打字")
  machine.update(now:132,keyboard:false,idleSeconds:0,sync:false,sleepAfter:60)
  expect(machine.state == .idle,"禁用同步")
  machine.interact(.greeting,now:133,duration:1)
  machine.update(now:133.5,keyboard:false,idleSeconds:0,sync:true,sleepAfter:60)
  expect(machine.state == .greeting,"互动持续")
  machine.update(now:134,keyboard:false,idleSeconds:0,sync:true,sleepAfter:60)
  expect(machine.state == .idle,"单次互动回待机")
  let sheet = try SpriteSheet(url:URL(fileURLWithPath:"Resources/spritesheet.png"))
  expect(sheet.frames.values.reduce(0){$0+$1.count} == 185,"预缓存含进食的 185 个主动作帧")
  expect(sheet.clips.count == 22,"10 个主动作与 12 个过渡片段")
  expect(sheet.clip(.movingRight).images.count == 24,"8 帧走路扩展为 24 帧")
  expect(sheet.clip(.typing).images.count == 18,"6 帧打字扩展为 18 帧")
  expect(sheet.transition(from:.idle,to:.movingRight)!.images.count == 22,"真实起身姿态与补间")
  // Check alpha occupancy of every cached frame; wrong coordinate direction would include blanks.
  for clip in sheet.clips.values { for image in clip.images {
   let c = CGContext(data:nil,width:256,height:240,bitsPerComponent:8,bytesPerRow:1024,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
   c.draw(image,in:CGRect(x:0,y:0,width:256,height:240)); let bytes = c.data!.assumingMemoryBound(to:UInt8.self)
   var opaque = 0; var clear = 0
   for p in 0..<(256*240) { if bytes[p*4+3] > 8 { opaque += 1 }; if bytes[p*4+3] == 0 { clear += 1 } }
   expect(opaque > 100 && clear > 100,"有效透明帧")
  } }
  let animator = SpriteAnimator(sheet:sheet)
  animator.setState(.sleeping)
  for _ in 0..<100 { animator.advance(0.25,speed:1) }
  expect(animator.index == 21 && animator.finished,"休息停留闭眼帧")
  let sleepingImage = animator.image
  animator.setState(.typing)
  expect(animator.index == 0 && animator.isTransitioning,"唤醒进入自然姿态过渡")
  expect(animator.image === sleepingImage,"中断时保留当前画面不跳回坐姿")
  for _ in 0..<100 { animator.advance(0.25,speed:2) }
  expect(animator.index < 18 && !animator.finished,"循环打字不越界")
  animator.setState(.movingRight)
  for _ in 0..<100 { animator.advance(0.05,speed:1) }
  expect(!animator.isTransitioning && !animator.finished,"跨动作通过待机姿态衔接到循环")
  animator.setState(.idle)
  expect(animator.isTransitioning,"走路回坐姿有专用过渡")
  for _ in 0..<30 { animator.advance(0.05,speed:1) }
  expect(!animator.isTransitioning && animator.state == .idle,"回到待机")
  animator.setState(.sleeping)
  for _ in 0..<20 { animator.advance(0.05,speed:1) }
  expect(animator.finished && animator.index == 21,"趴卧过渡结束后不闪回坐姿")
  let pack = try PetResourcePack.load(directory:URL(fileURLWithPath:"assets"))
  expect(pack.definition.id == "huahua", "花花保持默认资源包")
  expect(pack.animationsURL.lastPathComponent == "Animations", "元数据驱动的动画目录")
  let temporary = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  try FileManager.default.createDirectory(at:temporary,withIntermediateDirectories:true)
  defer { try? FileManager.default.removeItem(at:temporary) }
  let legacyDirectory=temporary.appendingPathComponent("Legacy")
  try FileManager.default.createDirectory(at:legacyDirectory,withIntermediateDirectories:true)
  let sourceDirectory=URL(fileURLWithPath:"Resources/Animations",isDirectory:true)
  var legacyManifest=try JSONSerialization.jsonObject(with:Data(contentsOf:sourceDirectory.appendingPathComponent("manifest.json"))) as! [String:Any]
  var legacyClips=legacyManifest["clips"] as! [String:[String:Any]]
  for name in ["eating","idle-eating","eating-idle"] { legacyClips.removeValue(forKey:name) }
  for entry in legacyClips.values {
   let file=entry["file"] as! String
   try FileManager.default.createSymbolicLink(at:legacyDirectory.appendingPathComponent(file),withDestinationURL:sourceDirectory.appendingPathComponent(file))
  }
  legacyManifest["clips"]=legacyClips
  try JSONSerialization.data(withJSONObject:legacyManifest).write(to:legacyDirectory.appendingPathComponent("manifest.json"))
  let legacySheet=try SpriteSheet(animationsDirectory:legacyDirectory)
  expect(legacySheet.clip(.eating).images.first === legacySheet.clip(.idle).images.first,"旧宠物包缺少进食动作时可安全回退")
  for folder in ["../outside", "/absolute", "..", "", "nested/subfolder", "nested\\subfolder"] {
   let data = try JSONSerialization.data(withJSONObject:["id":"test","displayName":"Test","description":"Test","animationsDirectory":folder])
   try data.write(to:temporary.appendingPathComponent("pet.json"))
   do { _ = try PetResourcePack.load(directory:temporary); expect(false,"拒绝非法资源路径") }
   catch { expect(true,"拒绝非法资源路径") }
  }
  // Drive the same completion path as the app, across all menu speeds.
  for speed in [0.5, 1.0, 1.5, 2.0] {
   let wave = SpriteAnimator(sheet:sheet)
   var interaction = PetStateMachine()
   interaction.interact(.greeting,now:0,duration:100)
   wave.setState(.greeting)
   for _ in 0..<300 {
    wave.advance(1.0/60,speed:speed)
    if wave.finished && interaction.completeInteraction() { wave.setState(.idle) }
   }
   expect(interaction.state == .idle && wave.state == .idle && !wave.isTransitioning,"招手完成后立即收爪并回待机")
   expect(!interaction.completeInteraction(),"循环待机不重复结束")
  }
  var resident = PetStateMachine()
  resident.setInBed(true)
  for now in [0.0, 1.0, 20.0, 100.0] {
   resident.update(now:now,keyboard:true,idleSeconds:0,sync:true,sleepAfter:60)
   resident.interact(.greeting,now:now,duration:1)
   expect(resident.state == .sleeping,"入窝后键盘和互动不能唤醒")
  }
  resident.reset(); expect(resident.state == .sleeping,"唤醒复位仍保留窝内睡眠")
  expect(!resident.completeInteraction(),"睡眠不会被单次动作结束唤醒")
  resident.setInBed(false)
  expect(resident.state == .idle,"出窝恢复待机")
  resident.update(now:101,keyboard:true,idleSeconds:0,sync:true,sleepAfter:60)
  expect(resident.state == .typing,"出窝恢复键盘同步")
  for size in [96.0,144,240] {
   let bed = CGRect(x:-1200,y:80,width:size*1.7,height:size*0.78)
   let petSize = CGSize(width:size*256/192,height:size*240/192)
   let origin = CatBedGeometry.restingOrigin(bed:bed,petSize:petSize,size:size)
   let anchor = CatBedGeometry.anchor(petFrame:CGRect(origin:origin,size:petSize),size:size)
   expect(CatBedGeometry.contains(anchor,bed:bed),"不同尺寸与负坐标屏幕入窝")
   expect(!CatBedGeometry.contains(CGPoint(x:bed.maxX+1,y:bed.midY),bed:bed),"窝外不误触发睡眠")
   expect(!CatBedGeometry.contains(CGPoint(x:bed.minX,y:bed.minY),bed:bed),"透明边角不算入窝")
  }
  for onTop in [false,true] {
   let layers = PetLayerOrder.levels(onTop:onTop)
   expect(layers.pet.rawValue > layers.bed.rawValue,"拖动猫窝时花花始终在更高图层")
   expect(layers.pet == (onTop ? NSWindow.Level.floating : NSWindow.Level.normal),"保持花花置顶设置的语义")
  }
  func pixels(_ image:CGImage)->Data {
   let c=CGContext(data:nil,width:256,height:240,bitsPerComponent:8,bytesPerRow:1024,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
   c.draw(image,in:CGRect(x:0,y:0,width:256,height:240))
   return Data(bytes:c.data!,count:256*240*4)
  }
  let enter=sheet.transition(from:.idle,to:.eating)!, exitMeal=sheet.transition(from:.eating,to:.idle)!
  expect(pixels(enter.images.first!) == pixels(sheet.clip(.idle).images.first!),"俯身以原坐姿精确起帧")
  expect(pixels(enter.images.last!) == pixels(sheet.clip(.eating).images.first!),"俯身与进食循环精确对接")
  expect(pixels(exitMeal.images.first!) == pixels(sheet.clip(.eating).images.first!),"进食循环与抬头精确对接")
  expect(pixels(exitMeal.images.last!) == pixels(sheet.clip(.idle).images.first!),"抬头精确回到原坐姿")
  let chew=SpriteAnimator(sheet:sheet); chew.setState(.eating)
  for _ in 0..<60 { chew.advance(1.0/60,speed:1) }
  let beforeReturn=chew.image; chew.setState(.idle)
  expect(chew.image === beforeReturn,"吃完不会跳到另一个咀嚼姿态")
  for _ in 0..<150 { chew.advance(1.0/60,speed:1) }
  expect(chew.state == .idle && !chew.isTransitioning,"完成咀嚼周期后完整抬头回坐姿")
  for size in [96.0,144,240] {
   let bowlSize=FeedingLayout.bowlSize(petSize:size)
   expect(bowlSize.width == size*0.495 && bowlSize.height < size*0.31,"猫碗缩小并保持素材比例")
   let bowlRect=CGRect(origin:.zero,size:bowlSize)
   let petSize=CGSize(width:size*256/192,height:size*240/192)
   let origin=FeedingLayout.petOrigin(bowl:bowlRect,petFrameSize:petSize,petSize:size)
   expect(origin.x+petSize.width/2 < bowlRect.midX,"碗在花花口鼻右前方")
  }
  for top in [false,true] {
   let pet=PetLayerOrder.levels(onTop:top).pet
   expect(FeedingLayout.bowlLevel(petLevel:pet).rawValue < pet.rawValue,"猫碗不能遮住花花")
  }
  func mask(_ paint:(CGContext)->Void)->Data {
   let c=CGContext(data:nil,width:320,height:280,bitsPerComponent:8,bytesPerRow:1280,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
   c.setShouldAntialias(false); c.setFillColor(NSColor.red.cgColor);paint(c)
   return Data(bytes:c.data!,count:320*280*4)
  }
  let occlusionPet=CGRect(x:20,y:20,width:256,height:240)
  let occlusionBowl=CGRect(origin:CGPoint(x:20+110*192.0/144,y:20-6*192.0/144),size:FeedingLayout.bowlSize(petSize:192))
  let seatedMask=mask { c in FeedingOcclusion.drawForeground(in:c,bowl:occlusionBowl,pet:occlusionPet,feedingPosture:false) { c.fill(occlusionBowl) } }
  let wholeBowl=mask { $0.fill(occlusionBowl) }
  expect(seatedMask == wholeBowl,"坐姿时整只碗在爪子前，不能只遮碗沿")
  let feedingMask=mask { c in FeedingOcclusion.drawForeground(in:c,bowl:occlusionBowl,pet:occlusionPet,feedingPosture:true) { c.fill(occlusionBowl) } }
  let mouthMask=mask { $0.fill(FeedingOcclusion.mouth(in:occlusionPet)) }
  let pawMask=mask { $0.fill(FeedingOcclusion.nearPaw(in:occlusionPet).intersection(occlusionBowl)) }
  var mouthClear=true,pawCovered=true
  for offset in stride(from:3,to:feedingMask.count,by:4) {
   if mouthMask[offset]>0 && feedingMask[offset]>0 { mouthClear=false }
   if pawMask[offset]>0 && feedingMask[offset]==0 { pawCovered=false }
  }
  expect(mouthClear,"进食时口鼻保护区不被碗遮挡")
  expect(pawCovered,"进食时靠碗的爪子完整位于碗后")
  var meal = FeedingSession()
  expect(meal.canAccept && meal.remaining == 0,"每次启动为空碗")
  expect(meal.beginTransfer(),"预留投放事务")
  expect(!meal.beginTransfer(),"移动文件期间不能二次投放")
  meal.transferCompleted(success:false)
  expect(meal.canAccept && meal.remaining == 0,"移动失败不出现猫粮")
  expect(meal.beginTransfer(),"失败后可重试")
  meal.transferCompleted(success:true)
  expect(meal.phase == .eating && meal.remaining == 1,"移动成功后满碗进食")
  expect(!meal.beginTransfer(),"进食期间拒绝文件")
  expect(!meal.advance(15) && meal.remaining == 0.5,"15 秒猫粮剩一半")
  expect(!meal.advance(14.9) && !meal.canAccept,"未满 30 秒不能再投放")
  expect(meal.advance(0.2) && meal.canAccept && meal.remaining == 0,"30 秒后清空并解锁")
  var eater = PetStateMachine(); eater.setInBed(true); eater.beginEating()
  eater.update(now:10,keyboard:true,idleSeconds:100,sync:true,sleepAfter:30)
  eater.interact(.greeting,now:10,duration:1); eater.setInBed(true)
  expect(eater.state == .eating && !eater.inBed,"吃饭唤醒睡眠且不受键盘点击打断")
  eater.reset(); expect(eater.state == .eating,"系统暂停不丢失进食优先级")
  eater.finishEating(now:40)
  eater.update(now:41,keyboard:true,idleSeconds:100,sync:true,sleepAfter:30)
  expect(eater.state == .idle && !eater.inBed,"吃完保持初始坐姿不回窝")
  eater.update(now:43,keyboard:true,idleSeconds:0,sync:true,sleepAfter:30)
  expect(eater.state == .typing,"短暂坐姿后恢复键盘同步")
  eater.finishEating(now:50); eater.setInBed(true)
  eater.update(now:51,keyboard:true,idleSeconds:0,sync:true,sleepAfter:30)
  expect(eater.state == .sleeping,"吃完后主动回窝仍保持睡眠")
  let fixture = temporary.appendingPathComponent("fixture.txt")
  try Data("disposable test".utf8).write(to:fixture)
  let validated = try TrashService.validate([fixture])
  expect(validated == fixture,"允许单个本机普通文件")
  for urls in [[URL](),[fixture,fixture],[temporary],[URL(string:"https://example.invalid/file")!]] {
   do { _ = try TrashService.validate(urls); expect(false,"拒绝不支持的投放") } catch { expect(true,"拒绝不支持的投放") }
  }
  expect(FileManager.default.fileExists(atPath:fixture.path),"拒绝投放不影响原文件")
  let suite = "HuahuaTests.\(UUID().uuidString)"; let defaults = UserDefaults(suiteName:suite)!
  let settings = SettingsManager(defaults:defaults); settings.size = 192; settings.origin = NSPoint(x:123,y:456)
  let restored = SettingsManager(defaults:defaults)
  expect(restored.size == 192 && restored.origin == NSPoint(x:123,y:456),"位置与大小存储")
  defaults.removePersistentDomain(forName:suite)
  print("PASS：\(checks) 项断言，图集、透明通道、状态、频率、动画循环与设置存储")
 }
}
