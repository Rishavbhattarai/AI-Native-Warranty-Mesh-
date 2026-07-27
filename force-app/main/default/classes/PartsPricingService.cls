public with sharing class PartsPricingService {
  public class PartPricing {
    public String partName;
    public Decimal price;
  }

  public static PartPricing getPartPricing(String partId) {
    HttpRequest req = new HttpRequest();
    req.setEndpoint('callout:Parts_Pricing_API/products/' + partId);
    req.setMethod('GET');
    req.setTimeout(10000);

    Http http = new Http();
    HttpResponse res = http.send(req);

    if (res.getStatusCode() != 200) {
      throw new PartsPricingServiceException(
        'Parts pricing lookup failed with status ' + res.getStatusCode() + '.'
      );
    }

    Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(
      res.getBody()
    );
    PartPricing pricing = new PartPricing();
    pricing.partName = (String) body.get('title');
    Object priceValue = body.get('price');
    pricing.price = priceValue != null
      ? Decimal.valueOf(String.valueOf(priceValue))
      : null;
    return pricing;
  }

  public class PartsPricingServiceException extends Exception {
  }
}
