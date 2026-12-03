#!/bin/bash
set -e

APP=RetroBoy 

cd QML 

qmake

make

cp RetroBoy ../RetroBoy

cd ..

./$APP

