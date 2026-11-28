# Amazon Rekognition — CompareFaces

This Terraform root (`src/aws/rekognition/`) provisions a single IAM role, `northflank-workload-role`, that the backend assumes (via the Northflank BYOC role) to call **`rekognition:DetectFaces`** and **`rekognition:CompareFaces`**.

`CompareFaces` is a stateless API that operates directly on the bytes of two images, so the backend calls the AWS SDK directly.

## How the backend gets credentials

1. Northflank's `northflank-byoc` role (account `381492143095`) assumes `northflank-workload-role` using the shared `sts:ExternalId`.
2. The backend pod receives short-lived credentials (access key, secret, session token) from the platform.
3. The backend builds the AWS SDK client from those ambient credentials and calls `CompareFaces`.

The role ARN is exported as the `role_arn` Terraform output.

## C# example

Add the `AWSSDK.Rekognition` NuGet package:

```
dotnet add package AWSSDK.Rekognition
```

### Compare two photos

```csharp
using Amazon.Rekognition;
using Amazon.Rekognition.Model;

// Client picks up ambient credentials (access key / secret / session token)
// injected by the platform after assuming northflank-workload-role.
var client = new AmazonRekognitionServiceClient(RegionEndpoint.EuWest2);

// imageA / imageB are the raw bytes of the two photos (JPEG or PNG).

// Enforce exactly one face per image before comparing. CompareFaces has no
// single-face option — with multiple faces it silently compares the best pair,
// so we validate the count up front and reject anything else.
await EnsureSingleFaceAsync(client, imageA);
await EnsureSingleFaceAsync(client, imageB);

var response = await client.CompareFacesAsync(new CompareFacesRequest
{
    SourceImage = new Image { Bytes = imageA },
    TargetImage = new Image { Bytes = imageB },
    FaceComparisonThreshold = 80f, // 0-100; higher = stricter match
});

// response.Similarity is 0-100 (higher = more likely the same person).
// response.FaceMatches contains per-face detail for matches above the threshold.
Console.WriteLine($"Similarity: {response.Similarity:P0}");

foreach (var match in response.FaceMatches)
{
    var sourceBox = match.SourceFaceBox;
    var targetBox = match.TargetFaceBox;
    Console.WriteLine(
        $"Match: {match.Similarity:P0} " +
        $"(source face at {sourceBox.Left:F2},{sourceBox.Top:F2} " +
        $"{sourceBox.Width:F2}x{sourceBox.Height:F2}, " +
        $"confidence {match.SourceFaceConfidence:P0})");
}

// Rejects the image unless it contains exactly one face.
static async Task EnsureSingleFaceAsync(AmazonRekognitionServiceClient client, byte[] imageBytes)
{
    var detected = await client.DetectFacesAsync(new DetectFacesRequest
    {
        Image = new Image { Bytes = imageBytes },
        // Optional: raise MinimumConfidence to ignore low-quality/partial faces.
        MinimumConfidence = 80f,
    });

    if (detected.FaceDetails.Count != 1)
    {
        throw new InvalidOperationException(
            $"Expected exactly one face, but detected {detected.FaceDetails.Count}.");
    }
}
```

### Notes

- **Input formats:** JPEG, PNG, PPM, PGM. Pass the raw bytes (decode first from base64 from NIN check).
- **`FaceComparisonThreshold`** (0–100, default 80): a face pair is reported in `FaceMatches` only if its similarity meets the threshold. `response.Similarity` always reflects the best-matching pair regardless.
- **One face per image (enforced):** `CompareFaces` has no single-face option — with multiple faces it silently compares the best pair. We prevent this by calling `DetectFaces` on each image first and rejecting unless exactly one face is found (see `EnsureSingleFaceAsync`).
- **Region:** the role is global (IAM), but the SDK client must target the region where you call Rekognition, here, `eu-west-2` to match the Terraform provider.
- **No stored data:** `CompareFaces` does not persist anything; no collection or cleanup is required.
