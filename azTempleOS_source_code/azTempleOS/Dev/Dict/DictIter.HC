

// used to iter into the dict
class DictIter {

  U8* key, *value;

  // don't touch that
  U64 bucket_index;
  DictEntry* entry;
  Dict* dict;
  U64 count;
};



DictIter* DictIterMk(Dict* dict){
  /* Make a DictIter structure to iterate through the dict
   * Return NULL if the DictIter allocation failled
   * Return NULL if the dict is NULL
   */

  if (dict == NULL) return NULL;

  DictIter* diter = MAlloc(sizeof(DictIter));

  if (diter == NULL) return NULL;

  diter->key = NULL;
  diter->value = NULL;
  diter->entry = NULL;
  diter->bucket_index = 0;
  diter->count = dict->count;
  diter->dict = dict;

  return diter;
}


U0 DictIterFree(DictIter** diter){
  /* Free the dict iteraction */

  if (diter == NULL || *diter == NULL) return;

  Free(*diter);
  *diter = NULL;
}


I64 DictNext(DictIter* diter){
  /* Iter on the next value in the dict
   * Return -1 if it reach the end of the dict
   * Return 1 if the DictIter is NULL
   * Return 2 if the dict increase or decrease a value in the dict
   * Return 0 if the next iteration worked
   */

  if (diter == NULL) return 1;

  if (diter->dict->count != diter->count) return 2;

  // If the iteration is in a bucket
  if (diter->entry != NULL && diter->entry->next != NULL){

    DictEntry *tmp = diter->entry->next;

    diter->entry = tmp;
    diter->key = tmp->key;
    diter->value = tmp->value;
    return 0;
  }

  U64 index = diter->bucket_index;

  // if it reached the end of a bucket, it change the bucket
  if (diter->entry != NULL && diter->entry->next == NULL) index++;

  DictEntry **buckets = diter->dict->buckets;

  while (index < diter->dict->capacity && buckets[index] == NULL) index++;

  // if the bucket index is out of range, it's the end of the iter
  if (index >= diter->dict->capacity) return -1;

  DictEntry *entry = buckets[index];

  diter->entry = entry;
  diter->key = entry->key;
  diter->value = entry->value;
  diter->bucket_index = index;

  return 0;  
}


I64 DictIterGet(DictIter* diter, U8** key, U8** value){
  /* Get the key/value from the iterator structure 
   * Return 1 if the DictIter is NULL
   * Return 2 if the DictIter is not initialised with the first value
     (Use DictNext to initialise it)
   * Return 0 if all is good
   */

  if (diter == NULL) return 1;

  if (diter->key == NULL || diter->entry == NULL) return 2;

  *key = diter->key;
  *value = diter->value;

  return 0;
}


















