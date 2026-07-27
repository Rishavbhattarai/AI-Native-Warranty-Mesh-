@isTest
private class PartsPricingServiceTest {
  private class SuccessMock implements HttpCalloutMock {
    public HttpResponse respond(HttpRequest req) {
      System.assertEquals('GET', req.getMethod());
      System.assert(req.getEndpoint().endsWith('/products/1'));

      HttpResponse res = new HttpResponse();
      res.setStatusCode(200);
      res.setHeader('Content-Type', 'application/json');
      res.setBody('{"id":1,"title":"Drain Pump Assembly","price":42.99}');
      return res;
    }
  }

  private class ErrorMock implements HttpCalloutMock {
    public HttpResponse respond(HttpRequest req) {
      HttpResponse res = new HttpResponse();
      res.setStatusCode(500);
      res.setBody('Internal Server Error');
      return res;
    }
  }

  @isTest
  static void testGetPartPricingReturnsPriceFromCallout() {
    Test.setMock(HttpCalloutMock.class, new SuccessMock());

    Test.startTest();
    PartsPricingService.PartPricing pricing = PartsPricingService.getPartPricing(
      '1'
    );
    Test.stopTest();

    System.assertEquals('Drain Pump Assembly', pricing.partName);
    System.assertEquals(42.99, pricing.price);
  }

  @isTest
  static void testGetPartPricingThrowsOnNonSuccessStatus() {
    Test.setMock(HttpCalloutMock.class, new ErrorMock());

    Boolean threw = false;
    Test.startTest();
    try {
      PartsPricingService.getPartPricing('1');
    } catch (PartsPricingService.PartsPricingServiceException ex) {
      threw = true;
      System.assert(ex.getMessage().contains('500'));
    }
    Test.stopTest();

    System.assert(
      threw,
      'Expected a PartsPricingServiceException for a non-200 response'
    );
  }
}
