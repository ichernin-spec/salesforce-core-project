trigger contactTrigger on Contact (after insert) {
    List<Case> casesToCreate = new List<Case>();  
    
    for (Contact c : Trigger.new) {
          if (c.Email != null) {
              System.debug('New contact created with email: ' + c.Email);
          }

          Case newCase = new Case(
              ContactId = c.Id,
              Subject = 'New Contact Created: ' + c.FirstName + ' ' + c.LastName,
              Status = 'New'
          );
          casesToCreate.add(newCase);
      }

    if (!casesToCreate.isEmpty()) {
        insert casesToCreate;
    }
}
