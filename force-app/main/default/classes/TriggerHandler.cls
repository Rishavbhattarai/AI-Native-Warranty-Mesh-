public virtual class TriggerHandler {
  @TestVisible
  private static Set<String> executedHandlers = new Set<String>();

  @TestVisible
  private String handlerName;

  public TriggerHandler() {
    this.handlerName = String.valueOf(this).split(':')[0];
  }

  public void run() {
    if (!Trigger.isExecuting) {
      throw new TriggerHandlerException(
        'TriggerHandler.run() can only be called from a trigger context.'
      );
    }

    // Keyed by handler + operation so sequential DML (e.g. insert then update
    // in the same transaction) still runs, while true re-entrant recursion
    // within the same operation is blocked.
    String executionKey = handlerName + '.' + Trigger.operationType;
    if (executedHandlers.contains(executionKey) && !allowRecursion()) {
      return;
    }
    executedHandlers.add(executionKey);

    if (Trigger.isBefore) {
      if (Trigger.isInsert) {
        beforeInsert();
      } else if (Trigger.isUpdate) {
        beforeUpdate();
      } else if (Trigger.isDelete) {
        beforeDelete();
      }
    } else {
      if (Trigger.isInsert) {
        afterInsert();
      } else if (Trigger.isUpdate) {
        afterUpdate();
      } else if (Trigger.isDelete) {
        afterDelete();
      } else if (Trigger.isUndelete) {
        afterUndelete();
      }
    }
  }

  @TestVisible
  protected virtual Boolean allowRecursion() {
    return false;
  }

  protected virtual void beforeInsert() {
  }
  protected virtual void beforeUpdate() {
  }
  protected virtual void beforeDelete() {
  }
  protected virtual void afterInsert() {
  }
  protected virtual void afterUpdate() {
  }
  protected virtual void afterDelete() {
  }
  protected virtual void afterUndelete() {
  }

  public class TriggerHandlerException extends Exception {
  }
}
