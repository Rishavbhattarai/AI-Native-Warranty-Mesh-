public class WarrantyExpirationSchedulable implements Schedulable {
  public void execute(SchedulableContext ctx) {
    Database.executeBatch(new WarrantyExpirationBatch(), 200);
  }
}
