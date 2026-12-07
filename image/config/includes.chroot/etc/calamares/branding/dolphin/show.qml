/* DolphinOS 安装过程幻灯片（Calamares slideshow API 2）。
 *
 * 为什么不用旧的图片列表（slideshowAPI: 1）：图片列表按原图原始
 * 尺寸呈现，slide*.png 是 1200x675，而 branding.desc 的窗口只有
 * 1000x640、1024x768 的小屏上幻灯片区更小，横幅必然溢出/显示不全
 * （Alpha 12 实报）。QML 版按「完整显示、保持宽高比、只缩小不
 * 放大」呈现：Image 的框取 min(可用区, 原图尺寸)，再用
 * PreserveAspectFit 等比贴合——任何窗口尺寸下整张图都看得全，
 * 大屏上最多到原图 1200x675、不上采样拉糊。
 *
 * 内容口径（Alpha 12 实报修复）：只轮播 slide1（欢迎）与 slide2
 * （四款主题）。原 slide3「安装前请注意·目标磁盘会被整盘清空」
 * 是安装开始前的警告，把它编进安装进行阶段的轮播是内容放错
 * 阶段——安装一旦开始磁盘已在清空、警告毫无意义，故摘除；
 * slide3.png 文件保留在 branding 目录里未引用，待以后放到安装前
 * 的界面（欢迎/分区环节）时再启用。
 */

import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation

    Timer {
        id: advanceTimer
        interval: 20000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        Image {
            anchors.centerIn: parent
            source: "slide1.png"
            // 先按可用区与原图尺寸取小，再等比贴合：只缩不放、不裁切。
            width: Math.min(parent.width, sourceSize.width > 0 ? sourceSize.width : parent.width)
            height: Math.min(parent.height, sourceSize.height > 0 ? sourceSize.height : parent.height)
            fillMode: Image.PreserveAspectFit
        }
    }

    Slide {
        Image {
            anchors.centerIn: parent
            source: "slide2.png"
            width: Math.min(parent.width, sourceSize.width > 0 ? sourceSize.width : parent.width)
            height: Math.min(parent.height, sourceSize.height > 0 ? sourceSize.height : parent.height)
            fillMode: Image.PreserveAspectFit
        }
    }

    function onActivate() {
        presentation.currentSlide = 0;
    }

    function onLeave() {
    }
}
