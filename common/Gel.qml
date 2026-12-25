import QtQuick

// Apple-like gel spring: quick, one small overshoot, settles in about 450ms.
// For pixel values. For 0..1 values set epsilon to 0.002.
SpringAnimation {
    spring: 4.4
    damping: 0.36
    mass: 1.1
    epsilon: 0.2
}
