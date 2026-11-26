import AppKit
import ImageIO
@main struct Preview {
 static func main() throws {
  let sheet=try SpriteSheet(url:URL(fileURLWithPath:"Resources/spritesheet.png"))
  let animator=SpriteAnimator(sheet:sheet)
  let url=URL(fileURLWithPath:"build/huahua-v2-preview.gif")
  let frameCount=300
  let dest=CGImageDestinationCreateWithURL(url as CFURL,"com.compuserve.gif" as CFString,frameCount,nil)!
  CGImageDestinationSetProperties(dest,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
  for i in 0..<frameCount {
   switch i { case 15: animator.setState(.greeting); case 50:animator.setState(.idle);case 65:animator.setState(.movingRight);case 110:animator.setState(.idle);case 135:animator.setState(.typing);case 180:animator.setState(.idle);case 210:animator.setState(.sleeping);case 260:animator.setState(.idle);default:break }
   animator.advance(1.0/30,speed:1)
   CGImageDestinationAddImage(dest,animator.image,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFUnclampedDelayTime:1.0/30,kCGImagePropertyGIFDelayTime:1.0/30]] as CFDictionary)
  }
  precondition(CGImageDestinationFinalize(dest));print(url.path)
 }
}
