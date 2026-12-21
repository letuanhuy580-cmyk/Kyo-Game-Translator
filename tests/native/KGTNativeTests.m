#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import "../../src/Providers/KGTHTTPTranslationProvider.h"
#import "../../src/Core/KGTTranslationPipeline.h"
#import "../../src/APIManager/KGTProviderAccount.h"
#import "../../src/APIManager/KGTConnectionProfile.h"
#import "../../src/APIManager/KGTConnectionProfileStore.h"

static NSData *gResponseData;
static NSInteger gStatusCode = 200;
static NSURLRequest *gLastRequest;
static NSData *gLastRequestBody;

@interface KGTMockURLProtocol : NSURLProtocol
+ (void)setStatus:(NSInteger)status json:(NSDictionary *)json;
+ (NSURLRequest *)lastRequest;
@end
@implementation KGTMockURLProtocol
+ (BOOL)canInitWithRequest:(NSURLRequest *)request { (void)request; return YES; }
+ (NSURLRequest *)canonicalRequestForRequest:(NSURLRequest *)request { return request; }
+ (void)setStatus:(NSInteger)status json:(NSDictionary *)json {
    NSError *error=nil; NSData *data=[NSJSONSerialization dataWithJSONObject:json options:0 error:&error];
    NSCAssert(data && !error, @"Could not serialize mocked provider response");
    @synchronized(self){gStatusCode=status;gResponseData=data;gLastRequest=nil;gLastRequestBody=nil;}
}
+ (NSURLRequest *)lastRequest { @synchronized(self){return gLastRequest;} }
- (void)startLoading {
    NSData *data=nil; NSInteger status=200;
    NSMutableURLRequest *captured=[self.request mutableCopy];
    NSData *capturedBody=captured.HTTPBody;
    NSInputStream *bodyStream=captured.HTTPBodyStream;
    if(!capturedBody && bodyStream){
        [bodyStream open];
        NSMutableData *buffer=[NSMutableData data];
        uint8_t chunk[2048];
        NSInteger count=0;
        while((count=[bodyStream read:chunk maxLength:sizeof(chunk)])>0){
            [buffer appendBytes:chunk length:(NSUInteger)count];
        }
        [bodyStream close];
        capturedBody=[buffer copy];
        captured.HTTPBody=capturedBody;
        captured.HTTPBodyStream=nil;
    }
    @synchronized(KGTMockURLProtocol.class){
        gLastRequest=[captured copy];
        gLastRequestBody=capturedBody;
        data=gResponseData;
        status=gStatusCode;
    }
    NSHTTPURLResponse *response=[[NSHTTPURLResponse alloc] initWithURL:self.request.URL statusCode:status HTTPVersion:@"HTTP/1.1" headerFields:@{@"Content-Type":@"application/json"}];
    [self.client URLProtocol:self didReceiveResponse:response cacheStoragePolicy:NSURLCacheStorageNotAllowed];
    if(data.length)[self.client URLProtocol:self didLoadData:data];
    [self.client URLProtocolDidFinishLoading:self];
}
- (void)stopLoading {}
@end

@interface KGTTestVault : KGTCredentialVault @end
@implementation KGTTestVault
- (NSString *)credentialForIdentifier:(NSString *)identifier error:(NSError **)error {
    (void)identifier;(void)error;return @"unit-test-key";
}
@end

static KGTProviderAccount *MakeAccount(NSString *provider, NSString *model, NSString *endpoint) {
    return [[KGTProviderAccount alloc] initWithAccountIdentifier:[@"test-" stringByAppendingString:provider]
        providerIdentifier:provider displayName:@"CI" credentialIdentifier:@"test-credential"
        modelIdentifier:model endpointURLString:endpoint enabled:YES];
}
static KGTHTTPTranslationProvider *MakeProvider(NSString *provider, NSString *model, NSString *endpoint) {
    NSURLSessionConfiguration *configuration=[NSURLSessionConfiguration ephemeralSessionConfiguration];
    configuration.protocolClasses=@[KGTMockURLProtocol.class];
    return [[KGTHTTPTranslationProvider alloc] initWithAccount:MakeAccount(provider,model,endpoint)
        credentialVault:[[KGTTestVault alloc] init] sessionConfiguration:configuration];
}
static NSDictionary *LastBody(void) {
    NSData *data=nil;
    @synchronized(KGTMockURLProtocol.class){data=gLastRequestBody;}
    NSCAssert(data.length>0, @"Mock URLProtocol did not capture an HTTP body.");
    NSError *error=nil;
    NSDictionary *json=[NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
    NSCAssert(json && !error, @"Request body was not valid JSON: %@", error);
    return json;
}
static NSString *CallProvider(KGTHTTPTranslationProvider *provider,NSError **outError) {
    dispatch_semaphore_t sem=dispatch_semaphore_create(0);__block NSString *result=nil;__block NSError *failure=nil;
    [provider translateText:@"Hello" sourceLanguage:@"en" targetLanguage:@"vi" mode:KGTTranslationModeQuick
        completion:^(NSString *text,NSError *error){result=[text copy];failure=error;dispatch_semaphore_signal(sem);}];
    NSCAssert(dispatch_semaphore_wait(sem,dispatch_time(DISPATCH_TIME_NOW,8*NSEC_PER_SEC))==0,@"Mock provider timed out");
    if(outError)*outError=failure;return result;
}
static void TestOpenAI(void) {
    [KGTMockURLProtocol setStatus:200 json:@{@"output":@[@{@"type":@"message",@"content":@[@{@"type":@"output_text",@"text":@"Xin chào"}]}]}];
    NSError *error=nil;NSString *result=CallProvider(MakeProvider(@"openai",@"test-model",nil),&error);
    NSCAssert([result isEqualToString:@"Xin chào"]&&!error,@"OpenAI parser failed");
    NSCAssert([[KGTMockURLProtocol.lastRequest valueForHTTPHeaderField:@"Authorization"] isEqualToString:@"Bearer unit-test-key"],@"OpenAI auth header wrong");
    NSCAssert([LastBody()[@"model"] isEqualToString:@"test-model"],@"OpenAI model missing");
    NSCAssert([LastBody()[@"input"] isKindOfClass:NSString.class],@"OpenAI Responses input missing");
    NSCAssert([KGTMockURLProtocol.lastRequest.URL.path isEqualToString:@"/v1/responses"],@"OpenAI must use the Responses API endpoint");
    NSCAssert([KGTMockURLProtocol.lastRequest.URL.scheme isEqualToString:@"https"],@"Provider must use HTTPS");
}
static void TestGemini(void) {
    [KGTMockURLProtocol setStatus:200 json:@{@"candidates":@[@{@"content":@{@"parts":@[@{@"text":@"Gemini OK"}]}}]}];
    NSError *error=nil;NSString *result=CallProvider(MakeProvider(@"gemini",@"gemini-test",nil),&error);
    NSCAssert([result isEqualToString:@"Gemini OK"]&&!error,@"Gemini parser failed");
    NSCAssert([[KGTMockURLProtocol.lastRequest valueForHTTPHeaderField:@"x-goog-api-key"] isEqualToString:@"unit-test-key"],@"Gemini auth header wrong");
}
static void TestDeepL(void) {
    [KGTMockURLProtocol setStatus:200 json:@{@"translations":@[@{@"text":@"DeepL OK"}]}];
    NSError *error=nil;NSString *result=CallProvider(MakeProvider(@"deepl",@"default",nil),&error);
    NSCAssert([result isEqualToString:@"DeepL OK"]&&!error,@"DeepL parser failed");
    NSCAssert([[KGTMockURLProtocol.lastRequest valueForHTTPHeaderField:@"Authorization"] isEqualToString:@"DeepL-Auth-Key unit-test-key"],@"DeepL auth header wrong");
    NSCAssert([LastBody()[@"target_lang"] isEqualToString:@"VI"],@"DeepL language code wrong");
}
static void TestCustom(void) {
    [KGTMockURLProtocol setStatus:200 json:@{@"data":@{@"translation":@"Custom OK"}}];
    NSError *error=nil;NSString *result=CallProvider(MakeProvider(@"custom",@"custom-model",@"https://mock.kgt.invalid/translate"),&error);
    NSCAssert([result isEqualToString:@"Custom OK"]&&!error,@"Custom parser failed");
    NSCAssert([LastBody()[@"target_language"] isEqualToString:@"vi"],@"Custom request target missing");
}
static void TestProviderError(void) {
    [KGTMockURLProtocol setStatus:429 json:@{@"error":@{@"message":@"rate limit reached"}}];
    NSError *error=nil;NSString *result=CallProvider(MakeProvider(@"openai",@"test-model",nil),&error);
    NSCAssert(!result&&error&&[error.localizedDescription containsString:@"rate limit"],@"HTTP error mapping failed");
}

@interface KGTFakeProvider : NSObject <KGTTranslationProviding>
@property(nonatomic,copy)NSString *resultText;
@property(nonatomic,copy)NSString *refinedText;
@end
@implementation KGTFakeProvider
- (void)translateText:(NSString *)text sourceLanguage:(NSString *)sourceLanguage targetLanguage:(NSString *)targetLanguage mode:(KGTTranslationMode)mode completion:(void (^)(NSString *,NSError *))completion {
    (void)text;(void)sourceLanguage;(void)targetLanguage;(void)mode;completion(self.resultText,nil);
}
- (void)refineText:(NSString *)text quickTranslation:(NSString *)quickTranslation sourceLanguage:(NSString *)sourceLanguage targetLanguage:(NSString *)targetLanguage completion:(void (^)(NSString *,NSError *))completion {
    (void)text;(void)quickTranslation;(void)sourceLanguage;(void)targetLanguage;completion(self.refinedText,nil);
}
@end
static void WaitForMain(BOOL (^done)(void)) {
    NSDate *deadline=[NSDate dateWithTimeIntervalSinceNow:5];
    while(!done()&&deadline.timeIntervalSinceNow>0)
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    NSCAssert(done(),@"Main queue completion timed out");
}
static void TestPipeline(void) {
    KGTFakeProvider *fake=[[KGTFakeProvider alloc]init];fake.resultText=@"  Quick result  ";fake.refinedText=@"Final result";
    KGTTranslationPipeline *pipeline=[[KGTTranslationPipeline alloc]initWithProvider:fake];
    __block BOOL done=NO;__block BOOL mainThread=NO;__block NSString *output=nil;
    [pipeline translateText:@"Hello" sourceLanguage:@"en" targetLanguage:@"vi" mode:KGTTranslationModeQuick completion:^(NSString *text,NSError *error){
        NSCAssert(!error,@"Pipeline returned unexpected error");output=[text copy];mainThread=NSThread.isMainThread;done=YES;
    }];
    WaitForMain(^BOOL{return done;});
    NSCAssert([output isEqualToString:@"Quick result"]&&mainThread,@"Pipeline trim/main-thread behavior failed");
    done=NO;
    [pipeline refineText:@"Hello" quickTranslation:@"Quick result" sourceLanguage:@"en" targetLanguage:@"vi" completion:^(NSString *text,NSError *error){
        NSCAssert(!error&&[text isEqualToString:@"Final result"],@"Pipeline refinement failed");done=YES;
    }];
    WaitForMain(^BOOL{return done;});
}
static void TestProfileRoles(void) {
    NSUserDefaults *defaults=NSUserDefaults.standardUserDefaults;
    [defaults removeObjectForKey:@"KGTConnectionProfilesV1"];
    [defaults removeObjectForKey:@"KGTActiveQuickProfileV1"];
    [defaults removeObjectForKey:@"KGTActiveAIProfileV1"];
    KGTConnectionProfileStore *store=[[KGTConnectionProfileStore alloc]init];
    KGTConnectionProfile *quick=[[KGTConnectionProfile alloc]initWithProfileIdentifier:@"ci-quick" providerIdentifier:@"openai" credentialIdentifier:@"cred-q" modelIdentifier:@"m-q" role:KGTConnectionProfileRoleQuick enabled:YES];
    KGTConnectionProfile *ai=[[KGTConnectionProfile alloc]initWithProfileIdentifier:@"ci-ai" providerIdentifier:@"gemini" credentialIdentifier:@"cred-ai" modelIdentifier:@"m-ai" role:KGTConnectionProfileRoleAIContext enabled:YES];
    NSCAssert([store saveProfile:quick error:nil]&&[store saveProfile:ai error:nil],@"Profile persistence failed");
    NSCAssert([[[store activeProfileForRole:KGTConnectionProfileRoleQuick] profileIdentifier] isEqualToString:@"ci-quick"],@"Quick role selection failed");
    NSCAssert([[[store activeProfileForRole:KGTConnectionProfileRoleAIContext] profileIdentifier] isEqualToString:@"ci-ai"],@"AI role selection failed");
    NSError *error=nil;
    NSCAssert(![store setActiveProfileIdentifier:@"ci-ai" forRole:KGTConnectionProfileRoleQuick error:&error]&&error,@"Role mismatch should be rejected");
    [store deleteProfileWithIdentifier:@"ci-quick" error:nil];
    NSCAssert([store activeProfileForRole:KGTConnectionProfileRoleQuick]==nil,@"Deleted active profile pointer must clear");
    [defaults removeObjectForKey:@"KGTConnectionProfilesV1"];
    [defaults removeObjectForKey:@"KGTActiveQuickProfileV1"];
    [defaults removeObjectForKey:@"KGTActiveAIProfileV1"];
}
int main(void) {
    @autoreleasepool {
        TestOpenAI();TestGemini();TestDeepL();TestCustom();TestProviderError();
        TestPipeline();TestProfileRoles();
        puts("Kyo Game Translator native provider/pipeline/profile tests: PASS");
    }
    return 0;
}
