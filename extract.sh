#! /bin/sh

tpath="./azTempleOS_source_code/"

if [ $# -eq 2 ];
then
  tpath="$1";
fi

find "$tpath" -type f -name "*.Z" | while IFS= read -r ligne
do
	./TOSZ/tosz -ascii "$ligne"
done
