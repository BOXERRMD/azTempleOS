#exe{Cd(__DIR__);};
#include "Dict"

//RawPrint(500,"Hello\n");

"Make dict\n";
Dict *d = DictMk;

"Make value\n";
U8* a = MAlloc(16);

"Copy the value\n";
StrCpy(a, "bonjour");

"Set a new entry in the dict\n";
DictSet(d, "azerty", a);

"COUNT = %d\n", d->count;

"-----------\n";

"Print the dict\n";
for (I64 i = 0; i<d->capacity; i++;){

  DictEntry *entry = d->buckets[i];

  while (entry != NULL){

    "KEY = %s   VALUE = %s\n", entry->key, entry->value; 
    entry = entry->next;
  }

}
