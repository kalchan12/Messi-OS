import QtQuick
import calamares.slideshow 1.0

Presentation {
    id: presentation
    width: 800
    height: 450

    Timer {
        interval: 8000
        running: true
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        Image {
            anchors.fill: parent
            source: "slide1.png"
            fillMode: Image.PreserveAspectFit
        }
    }
    Slide {
        Image {
            anchors.fill: parent
            source: "slide2.png"
            fillMode: Image.PreserveAspectFit
        }
    }
    Slide {
        Image {
            anchors.fill: parent
            source: "slide3.png"
            fillMode: Image.PreserveAspectFit
        }
    }
    Slide {
        Image {
            anchors.fill: parent
            source: "slide4.png"
            fillMode: Image.PreserveAspectFit
        }
    }
}
