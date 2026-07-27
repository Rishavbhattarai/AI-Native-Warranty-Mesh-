@isTest
private class TriggerHandlerTest {
  private class TestableHandler extends TriggerHandler {
  }

  @isTest
  static void testRunOutsideTriggerContextThrows() {
    TestableHandler handler = new TestableHandler();
    Boolean threw = false;
    try {
      handler.run();
    } catch (TriggerHandler.TriggerHandlerException e) {
      threw = true;
    }
    System.assert(
      threw,
      'run() should throw when not called from a trigger context'
    );
  }

  @isTest
  static void testDefaultAllowRecursionIsFalse() {
    TestableHandler handler = new TestableHandler();
    System.assertEquals(
      false,
      handler.allowRecursion(),
      'Recursion should be disallowed by default'
    );
  }
}
