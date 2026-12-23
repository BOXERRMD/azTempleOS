
class PileEntry{

  PileEntry* next;
  PileEntry* last;
  U8* value;           // Use FtoU to formate a float value to a unsigned int

  // Set to free the entry if it is a class.
  U0 (*destructor)(U8* entry);
};

class Pile{

  // TRUE if it's an extendable list, FALSE else.
  Bool extend;

  // size is used if extend=FALSE ONLY !
  I64 size;

  // if extend=TRUE, entry is the first index of a chained list.
  // if extend=FALSE, entry is the first index of a simple list.
  U8* entry;

  // Mark the top of the pile
  union{
    I64 top;
    PileEntry* top_entry;
  }

};


U0 PileEntryFree(PileEntry** entry){
  /* Free a pile entry
   * Set the entry pointer to NULL
   */
  if (entry == NULL || *entry == NULL) return;

  PileEntry* tmp = *entry;

  if (tmp->destructor != NULL)
    CallInd(tmp->destructor, tmp->value);

  Free(*entry);
  *entry = NULL;  
}


U0 PileFree(Pile** pile){
  /* Free a pile and pile entries
   * Set the pile pointer to NULL
   */

  if (pile == NULL || *pile == NULL) return;

  Pile* tmp = *pile;

  if (tmp->extend){

    PileEntry* entry = tmp->entry, *tmp_entry = NULL;
    while (entry != NULL){
      tmp_entry = entry->next;
      PileEntryFree(&entry);
      entry = tmp_entry;
    }
  }
  else
    Free(tmp->entry);  // it's a simple list

  Free(tmp);
  *pile = NULL;
}


Pile* PileMk(U64 size=100, Bool extend = FALSE){
  /* Create a pile.
   * You can define a size for the pile or make it extendable.
   * Set extend=TRUE to make it extendable. If the pile is extendable,
     the size is not more used.
   * Return a malloced pile
   * Return NULL if an malloced error occured
   */

  Pile* pile = MAlloc(sizeof(Pile));

  if (pile == NULL) return NULL;

  pile->extend=extend;
  pile->size = size;

  if (!(extend)){
    U8* list = CAlloc(sizeof(U8*)*size);
    if (list == NULL){
      Free(pile);
      return NULL;
    }
    pile->entry = list;
    pile->top = -1;
  }
  else{
    pile->entry = NULL;
    pile->top_entry = NULL;
  }

  return pile;
}


I64 PileAdd(Pile* pile, U8* value, U0 (*destructor)(U8*) = &Free){
  /* Add a value on the pile.
   * Return 1 if the pile is NULL
   * Return 2 if the pile is full
   * Return 3 if a malloced error occured on a extended pile
   * Return 0 if all good
   */

  if (pile == NULL) return 1;

  if (!(pile->extend)){
    if (pile->top+1 == pile->size) return 2;
    pile->top++;
    pile->entry[pile->top] = value;
  }
  else{
    PileEntry* entry = MAlloc(sizeof(PileEntry));
    if (entry == NULL) return 3;

    entry->next = NULL;
    entry->last = NULL;
    entry->value = value;
    entry->destructor = destructor;

    entry->last = pile->top_entry;
    pile->top_entry = entry;
  }
  return 0;
}


U8* PileTop(Pile* pile){
  /* Return the top of the pile.
   * Return NULL if the pile is NULL
   * Return NULL if the pile is empty
   */

  if (pile == NULL) return NULL;

  if (pile->extend){
    if (pile->top_entry != NULL)
      return pile->top_entry->value;
    return NULL;
  }
  if (pile->top > -1) 
    return pile->entry[pile->top];

  return NULL;
}


U8* PilePop(Pile* pile){
  /* Remove the top of the pile and retur
n the value.
   * Return NULL if the pile is NULL
   * Return NULL if the list is empty
   */

  if (pile == NULL) return NULL;

  U8* value = PileTop(pile);

  if (pile->extend){
    if (pile->top_entry != NULL){
      PileEntry* entry = pile->top_entry;
      pile->top_entry = pile->top_entry->last;
      PileEntryFree(&entry);
    }
  }
  else
    pile->top--;

  return value;
}


Bool IsPileEmpty(Pile* pile){
  /* Return True if the pile is empty
   * Return 1 if the pile is NULL
   */

  if (pile == NULL) return TRUE;

  if (pile->extend)
    return pile->top_entry == NULL;
  else
    return pile->top == -1;
}


I64 PileClear(Pile* pile){
  /* Clear the pile.
   * Return 1 if the pile is NULL
   * Return 0 if all good
   */

  if (pile == NULL) return 1;

  if (pile->extend){
    while (pile->top_entry != NULL)
      PilePop(pile);
  }
  else{
    while (pile->top != -1)
      PilePop(pile);
  }
  return 0;
}















