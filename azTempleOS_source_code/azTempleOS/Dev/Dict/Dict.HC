
#define DICT_DEFAULT_CAPACITY          16
#define DICT_ADD_CAPACITY_TRIGGER      0.75
#define DICT_ERROR_KEY_NOT_FOUND       'DictKey'

/*


                Dict
                 ||
                 \/
               Buckets
                 ||
            -------------
            ||   ||    ||
            \/   \/    \/
            [0]  [1]   [2]
            NULL NULL  ||
                       \/
                      Chained list if HashStr(entry1) == HashStr(entry2)



*/

class DictEntry {

  U8 *key;
  I64 key_len;

  U8 *value; // muste be a simple value or a pointer

  DictEntry *next;
  U0 (*destructor)(U8 *value);

};


class Dict {

  DictEntry **buckets; // DictEntry list
  U64 capacity;
  U64 count;
  U0 (*free_func)(U8 *value); // Can define a free function used automaticaly when an entry is removed
                       // Is is NULL, Free function is used.
};


Dict* DictMk(U0 (*free_func)(U8*) = &Free){
  /* Make a new empty dict
   * A "free function" can be passed to free entries when it remove an entry 
   * Return NULL if an error occured
   */

  Dict* new_dict = MAlloc(sizeof(Dict));


  if (new_dict == NULL) return NULL;

  new_dict->capacity = DICT_DEFAULT_CAPACITY;
  new_dict->count = 0;
  new_dict->free_func = free_func;

  
  DictEntry **buckets = CAlloc(sizeof(U8*)*DICT_DEFAULT_CAPACITY);

  if (buckets == NULL){
    Free(new_dict);
    return NULL;
  }

  new_dict->buckets = buckets;

  return new_dict;
}

U0 DictFreeValue2(U0 (*destructor)(U8*), U8 **value){
  /* Free a value 
   * the value must be a pointer to a pointer of the value
   */

  if (value == NULL || *value == NULL) return;

  if (destructor != NULL){

    CallInd(destructor, *value);
    *value = NULL;
  }
}

U0 DictFreeValue(Dict *dict, DictEntry *entry){
  /* Free a value.
   * Choise between two set function to free the value
   */

  if (entry->destructor != NULL)
    DictFreeValue2(entry->destructor, &(entry->value));
  else{
    if (dict->free_func != NULL) 
      DictFreeValue2(dict->free_func, &(entry->value));
  }
}

U0 DictFreeEntry(Dict *dict, DictEntry **entry){
  /* Free a dict entry
   * the entry must be a pointer to a pointer of the entry
   */

  if (entry == NULL || *entry == NULL) return;

  DictEntry *tmp = *entry;

  DictFreeValue(dict, tmp);

  Free(tmp->key);
  Free(tmp);
  *entry = NULL;
}

U0 DictFree(Dict **dict){
  /* Free a dict
   * the dict must be a pointer to a pointer of dict
   */

  if (dict == NULL || *dict == NULL) return;

  Dict *tmp_dict = *dict;
  DictEntry **buckets = tmp_dict->buckets;

  I64 i;
  for (i = 0; i<tmp_dict->capacity; i++){

    if (buckets[i] != NULL){

      DictEntry *entry = buckets[i];
      DictEntry *tmp_entry;
      while (entry != NULL){

        tmp_entry = entry->next;
        DictFreeEntry(tmp_dict, &entry);
        entry = tmp_entry;
      }
    }
  }
  Free(tmp_dict->buckets);
  Free(*dict);
  *dict = NULL;
}


I64 DictResize(Dict *dict){
  /* Resize a dict to add more free space 
   * Return 1 if the dict is NULL
   * Return 2 if the new buckets list malloc failled
   * Return 0 if all is good
   */

  if (dict == NULL) return 1;

  U64 old_capacity = dict->capacity;
  U64 new_capacity = old_capacity * 2;
  
  DictEntry **new_buckets = CAlloc(sizeof(U8*)*new_capacity);

  if (new_buckets == NULL) return 2;

  DictEntry **buckets = dict->buckets;

  U64 i;
  for (i=0; i<old_capacity; i++){

    DictEntry *entry = buckets[i];

    while (entry != NULL){

      DictEntry *next = entry->next;

      U64 new_index = HashStr(entry->key) % new_capacity;

      entry->next = new_buckets[new_index];
      new_buckets[new_index] = entry;

      entry = next;
    }

  }

  Free(dict->buckets);
  dict->buckets = new_buckets;
  dict->capacity = new_capacity;

  return 0;
}

I64 DictSet(Dict *dict, U8 *key, U8 *value, 
            U0 (*destructor)(U8*) = NULL){
  /* Set a new entry in the dict. The key is duplicated but not the value ! 
   * Return 1 if the dict or the key is NULL
   * Return 2 if the dict resize failled.
     If the resize failled, the key/value is not added and the dict stay unchanged
   * Return 3 if a DictEntry MAlloc failled
   * Return 4 if the duplicated malloced key failled
   * Return 0 if all is good
   */

  if (dict == NULL || key == NULL) return 1;

  I64 hash = HashStr(key);
  U64 index = hash % dict->capacity;

  I64 key_len = StrLen(key);

  DictEntry **buckets = dict->buckets;


  // Search if the key is already in the dict
  DictEntry *iterator = buckets[index];
  while (iterator != NULL){

    if (iterator->key_len == key_len && StrCmp(iterator->key, key) == 0) {
      // We found an existing key = to the new key.
      // The value is set with the new value passed in function parameters
      DictFreeValue(dict, iterator);
      iterator->value = value;
      iterator->destructor = destructor;
      return 0; 
    }
    else
      iterator = iterator->next;
  }


  // Resize the dict if needed
  if (dict->count >= dict->capacity*DICT_ADD_CAPACITY_TRIGGER){
    if (DictResize(dict) != 0) return 2;
    index = hash % dict->capacity;  // Get the new index after the dict resize
    buckets = dict->buckets;        // Get the new bucket list
  }


  DictEntry* new_entry = MAlloc(sizeof(DictEntry));

  if (new_entry == NULL) return 3;

  U8 *entry_key = MAlloc(key_len+1);  // Save a key copy

  if (entry_key == NULL) {
    Free(new_entry);        // Use a Free function instead of DictEntryFree because this entry is not initialised
    return 4;
  }

  StrCpy(entry_key, key);             // Save the key here
  new_entry->key = entry_key;
  new_entry->key_len = key_len;
  new_entry->value = value;
  new_entry->next = NULL;
  new_entry->destructor = destructor;

  if (buckets[index] == NULL){
    buckets[index] = new_entry;
  }
  else {
    new_entry->next = buckets[index];
    buckets[index] = new_entry;
  }

  dict->count++;

  return 0;  
}


U8* DictGet(Dict *dict, U8 *key){
 /* Get a value from a key in the dict
  * Throw a DICT_ERROR_KEY_NOT_FOUND if the key is not found
  * Return NULL if the dict or the key is NULL
  */

  if (dict == NULL || key == NULL) return NULL;

  I64 key_len = StrLen(key);
  I64 hash = HashStr(key);
  U64 index = hash % dict->capacity;

  DictEntry **buckets = dict->buckets;

  if (buckets[index] == NULL) {

    throw(DICT_ERROR_KEY_NOT_FOUND);
    return NULL;
  }

  DictEntry *iterator = buckets[index];

  while (iterator != NULL){

    if (iterator->key_len == key_len && StrCmp(iterator->key, key) == 0)
      return iterator->value;
    iterator = iterator->next;
  }
  throw(DICT_ERROR_KEY_NOT_FOUND);

  return NULL;

}


I64 DictRemove(Dict *dict, U8 *key){
  /* Remove an entry in the dict.
   * Return 1 if the dict or the key is NULL
   * Throw a DICT_ERROR_KEY_NOT_FOUND if the key is not found
   */

  if (dict == NULL || key == NULL) return 1;

  I64 key_len = StrLen(key);
  I64 hash = HashStr(key);
  U64 index = hash % dict->capacity;

  DictEntry **buckets = dict->buckets;

  if (buckets[index] == NULL){
    throw(DICT_ERROR_KEY_NOT_FOUND);
    return -1;
  }

  DictEntry *entry = buckets[index];
  DictEntry *previous = NULL;

  while (entry != NULL){

    if (entry->key_len == key_len && StrCmp(entry->key, key) == 0){
      
      if (previous == NULL)  // It's the first entry in the bucket
         buckets[index] = entry->next;      
      else
        previous->next = entry->next;

      DictFreeEntry(dict, &entry);
      dict->count--;
      return 0;
    }
    previous = entry;
    entry = entry->next;
  }

  throw(DICT_ERROR_KEY_NOT_FOUND);
}


I64 DictClean(Dict* dict){
  /* Clean the dict.
   * Free all entry but don't free the dict.
   * Return 1 if the dict is NULL
   */

  if (dict == NULL) return 1;

  DictEntry **buckets = dict->buckets;

  I64 i;
  for (i = 0; i<dict->capacity; i++){

    DictEntry *entry = buckets[i];

    while (entry != NULL){

      DictEntry *tmp = entry->next;
      DictFreeEntry(dict, &entry);
      entry = tmp;
    }
    buckets[i] != NULL;
  }

  dict->count = 0;
  return 0;
}


U8* DictGetFreeFunction(Dict *dict){
  /* Return the current free function set by the user
   * If the returned value is NULL, the Free function was used by defaut
   * If the dict is NULL, return NULL
   */

  if (dict == NULL) return NULL;

  return dict->free_func;
} 


U64 DictLen(Dict *dict){
  /* Return the current number of elements in the dict
   * If the dict is NULL, return 0
   */

  if (dict == NULL) return 0;

  return dict->count;
}


Bool DictIsEmpty(Dict *dict){
  /* Return 1 if the dict is empty, else 0
   * If the dict is NULL, return 0
   */

  if (dict == NULL) return 0;

  return dict->count == 0;
}


U0 DictPrint(Dict *dict){
  /* Print key and value for all entries */


  if (dict == NULL){
    "Dict not found.\n";
    return;
  }

  DictEntry **buckets = dict->buckets;

  I64 i;
  for (i = 0; i<dict->capacity; i++){

    if (buckets[i] != NULL){

      DictEntry *entry = buckets[i];
      while (entry != NULL){

        "BUCKET : %d\n   KEY = %s\n   VALUE = %P\n", i, entry->key, entry->value;
        entry = entry->next;
      }
    }
    else
      "BUCKET : %d  EMPTY\n", i;
  }

}


















